// shadcn-daisyui — interactive components.
// Two ways to use:
//   • Dead views / plain HTML:  import { initShadcnDaisyui } from "shadcn-daisyui"; initShadcnDaisyui()
//   • Phoenix LiveView:         import { Hooks } from "shadcn-daisyui"; new LiveSocket(..., { hooks: { ...Hooks } })
// The matching CSS is shadcn-daisyui.css.

// Counter for generating unique ids when a component root has none (needed for
// ARIA relationships like aria-controls / aria-activedescendant).
let a11yUid = 0

// Global listeners so the server side can open/close native <dialog> elements
// (dialog, sheet, drawer, command) via JS.dispatch — see
// ShadcnDaisyui.Components.show_modal/2 and hide_modal/2. `shadcn:show-dialog`
// is the same as `shadcn:show-modal` (the app shell's name for it). Registered
// once at module load; works for both dead views and LiveView.
// A page with an <.app_shell> (see "App shell" below)
const hasShell = () => !!document.querySelector(".app-shell")
if (typeof window !== "undefined" && !window.__shadcnDialogEvents) {
  window.__shadcnDialogEvents = true
  const show = (e) => {
    const el = e.target
    if (el && searchThisList(el)) return
    if (el && typeof el.showModal === "function" && !el.open) el.showModal()
    hostToasts() // toasts follow into the new modal, above it
  }
  window.addEventListener("shadcn:show-modal", show)
  window.addEventListener("shadcn:show-dialog", show)
  window.addEventListener("shadcn:hide-modal", (e) => {
    const el = e.target
    if (el && typeof el.close === "function" && el.open) el.close()
  })
  // From the server: push_show_modal/2 / push_hide_modal/2 push these (LiveView
  // dispatches them on window after the patch they came with).
  window.addEventListener("phx:shadcn:show-modal", (e) => openModal(e.detail && document.getElementById(e.detail.id)))
  window.addEventListener("phx:shadcn:hide-modal", (e) => serverClose(e.detail && document.getElementById(e.detail.id)))
  // Backdrop click closes a sheet / drawer / command dialog. These <dialog>s ARE
  // the panel, so a click on the ::backdrop and one on the panel's own padding
  // both target the dialog - tell them apart by the click point. One delegated
  // listener instead of inline onclick handlers keeps the markup CSP-safe.
  // (.modal dialogs close via their <form method="dialog" class="modal-backdrop">.)
  // On an app shell page every other dialog closes on a backdrop click too: a
  // .modal fills the screen, so a click on the dialog itself is outside its box;
  // any other dialog is the box, so the click point tells. An alert dialog
  // never closes on a backdrop click.
  document.addEventListener("click", (e) => {
    const d = e.target
    if (!(d instanceof HTMLDialogElement) || !d.open || e.detail === 0 || d.matches(".alert-dialog")) return
    const panel = d.matches(".sheet, .drawer-bottom, .command-dialog")
    if (!panel && !hasShell()) return
    const r = d.getBoundingClientRect()
    const inside = e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom
    if (!inside || (!panel && d.matches(".modal"))) d.close()
  })
}

// Server-opened modals. A modal with `show` renders `data-show` while the
// server wants it open: it opens as it appears (phx-mounted in a LiveView, the
// scan below in a dead view) and each time the attribute comes back, and
// closes when it goes. Closing from the server (that, or push_hide_modal/2) is
// marked so it doesn't run `on_close`; any other close (Esc, the backdrop, a
// close or Cancel button) clicks the dialog's own hidden [data-on-close]
// button, so LiveView runs its phx-click (an event or JS) like any click.
function openModal(el) {
  if (!el || typeof el.showModal !== "function") return
  if (!el.open) el.showModal()
  hostToasts() // toasts follow into the new modal, above it
}
function serverClose(el) {
  if (!el || typeof el.close !== "function" || !el.open) return
  el.__sdServerClose = true
  el.close()
}
if (typeof window !== "undefined" && typeof MutationObserver !== "undefined" && !window.__shadcnServerModals) {
  window.__shadcnServerModals = true
  const shown = (node) =>
    node.nodeType === 1 ? [node, ...node.querySelectorAll("dialog[data-show]")].filter((n) => n.matches("dialog[data-show]")) : []
  new MutationObserver((records) => {
    for (const r of records) {
      if (r.type === "attributes") {
        if (!(r.target instanceof HTMLDialogElement)) continue
        r.target.hasAttribute("data-show") ? openModal(r.target) : serverClose(r.target)
      } else {
        r.addedNodes.forEach((n) => shown(n).forEach(openModal))
      }
    }
  }).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["data-show"] })
  // A dead view opens its `show` modals on load; inside a LiveView phx-mounted
  // does (after the join patch, which would strip an earlier `open`).
  const scan = () =>
    document.querySelectorAll("dialog[data-show]").forEach((d) => { if (!d.closest("[data-phx-session]")) openModal(d) })
  // (after this module has finished loading: opening reaches the toast layer)
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", scan)
  else queueMicrotask(scan)
  // close doesn't bubble: listen in the capture phase
  document.addEventListener("close", (e) => {
    const d = e.target
    if (!(d instanceof HTMLDialogElement)) return
    if (d.__sdServerClose) { d.__sdServerClose = false; return }
    const action = [...d.querySelectorAll("[data-on-close]")].find((b) => b.closest("dialog") === d)
    if (action) action.click()
  }, true)
}

// App shell (<.app_shell>): the sidebar collapses to a 3rem icon rail and stays
// that way (localStorage "shadcn:sidebar"; the root layout's pre-paint script
// sets data-sidebar on <html> before first paint, and this sets it if that
// script is missing). `shadcn:toggle-sidebar` (toggle_sidebar/1: the grab strip
// and the "Collapse sidebar" row) toggles it, and so does Cmd/Ctrl+B outside
// fields on a page with a shell. There, every open dialog also closes when
// LiveView starts navigating to another page (a link in the Menu sheet or the
// search) - not on its other page-loading events (a reconnect, a patch).
// Window listeners only: CSP-safe, dead views and LiveView alike.
//
// The sidebar's navigation (#main-nav) keeps its scroll position from page to
// page. A LiveView navigation (navigate, push_navigate, back/forward) replaces
// the whole shell, and the new nav would start at the top: each nav remembers
// its scrollTop as it scrolls (and in sessionStorage "shadcn:sidebar-scroll",
// for a full page load in the same tab), and a new one gets it back, found by
// a MutationObserver - LiveView swaps and patches the page in one task, so
// that runs before the new nav's first paint. Then, if the active item
// ([aria-current="page"]) is out of view, it scrolls just enough to show it.
// Instantly, whatever the CSS's scroll-behavior. Collapsing or expanding does
// the same (the rail is shorter: no group labels); on phones the sidebar isn't
// shown and setting it does nothing.
//
// The rail scrolls like the open sidebar, so its tooltips (daisyUI's, on
// ::before/::after) would be clipped by it: the CSS makes them position: fixed
// at --shell-tip-x/y on <html> (the hovered row's right edge and middle),
// which this sets as the pointer enters a row and as the nav scrolls under it.
// On <html>, not the row, so a LiveView patch of the row can't drop them.
//
// A disabled button in the shell (Chat, where it isn't on) says why in its
// tooltip: a tap or click opens it (daisyUI's .tooltip-open) for two seconds,
// since a phone has no hover and iOS Safari doesn't focus a tapped button.
const TAP_TIP = '.app-shell .tooltip[aria-disabled="true"]'
const TAP_TIP_MS = 2000
let tapTip = null
function openTapTip(item) {
  closeTapTip()
  if (!item) return
  item.classList.add("tooltip-open")
  tapTip = { item, timer: setTimeout(closeTapTip, TAP_TIP_MS) }
}
function closeTapTip() {
  if (!tapTip) return
  clearTimeout(tapTip.timer)
  tapTip.item.classList.remove("tooltip-open")
  tapTip = null
}
const SIDEBAR_KEY = "shadcn:sidebar"
const NAV_SCROLL_KEY = "shadcn:sidebar-scroll"
const FIELD = "input, textarea, select, [contenteditable]"
let navScroll = null
function toggleSidebar() {
  const root = document.documentElement
  const next = root.dataset.sidebar === "collapsed" ? "open" : "collapsed"
  root.dataset.sidebar = next
  try { localStorage.setItem(SIDEBAR_KEY, next) } catch (_e) { /* private mode: not remembered */ }
  const nav = document.getElementById("main-nav")
  if (nav && nav.__sdNavScroll) restoreNavScroll(nav)
}
let railTip = null
function placeRailTip(item) {
  railTip = item
  const r = item.getBoundingClientRect()
  const style = document.documentElement.style
  style.setProperty("--shell-tip-x", r.right + "px")
  style.setProperty("--shell-tip-y", r.top + r.height / 2 + "px")
}
function keepNavScroll(nav) {
  nav.__sdNavScroll = true
  nav.addEventListener("scroll", () => {
    if (railTip && nav.contains(railTip)) placeRailTip(railTip)
    navScroll = nav.scrollTop
    try { sessionStorage.setItem(NAV_SCROLL_KEY, String(navScroll)) } catch (_e) { /* private mode */ }
  }, { passive: true })
  if (navScroll === null) {
    try { navScroll = Number(sessionStorage.getItem(NAV_SCROLL_KEY)) || 0 } catch (_e) { navScroll = 0 }
  }
  restoreNavScroll(nav)
}
function restoreNavScroll(nav) {
  nav.scrollTo({ top: navScroll, behavior: "instant" })
  const item = nav.querySelector('[aria-current="page"]')
  if (!item) return
  // shown whole, as far from the edge as the nav's padding (where the first
  // and last items rest)
  const pad = parseFloat(getComputedStyle(nav).paddingTop) || 0
  const n = nav.getBoundingClientRect()
  const r = item.getBoundingClientRect()
  if (r.top < n.top) nav.scrollBy({ top: r.top - n.top - pad, behavior: "instant" })
  else if (r.bottom > n.bottom) nav.scrollBy({ top: r.bottom - n.bottom + pad, behavior: "instant" })
}
if (typeof window !== "undefined" && !window.__shadcnShell) {
  window.__shadcnShell = true
  const root = document.documentElement
  if (!root.dataset.sidebar) {
    let saved = null
    try { saved = localStorage.getItem(SIDEBAR_KEY) } catch (_e) { /* private mode */ }
    root.dataset.sidebar = saved === "collapsed" ? "collapsed" : "open"
  }
  window.addEventListener("shadcn:toggle-sidebar", toggleSidebar)
  window.addEventListener("click", (e) => openTapTip(e.target instanceof Element && e.target.closest(TAP_TIP)))
  window.addEventListener("pointerover", (e) => {
    const item = e.target instanceof Element && e.target.closest(".app-shell-nav .tooltip")
    if (item) placeRailTip(item)
  }, { passive: true })
  window.addEventListener("keydown", (e) => {
    if (!(e.metaKey || e.ctrlKey) || e.altKey || e.shiftKey || (e.key || "").toLowerCase() !== "b") return
    if (e.target instanceof Element && e.target.closest(FIELD)) return
    if (!hasShell()) return
    e.preventDefault()
    toggleSidebar()
  })
  window.addEventListener("phx:page-loading-start", (e) => {
    const kind = e.detail && e.detail.kind
    if (kind && kind !== "redirect") return
    if (hasShell()) document.querySelectorAll("dialog[open]").forEach(serverClose)
  })
  // the nav on the page as it loads, then each new one
  const newNav = () => {
    const nav = document.getElementById("main-nav")
    if (nav && !nav.__sdNavScroll && nav.matches(".app-shell-nav")) keepNavScroll(nav)
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", newNav)
  else newNav()
  if (typeof MutationObserver !== "undefined") {
    new MutationObserver(() => { if (document.readyState !== "loading") newNav() })
      .observe(document.documentElement, { childList: true, subtree: true })
  }
}

// A phone on its side, with viewport-fit=cover: Safari runs the page behind the
// camera's cutout and says how much to leave. Chrome on an iPhone keeps the page
// clear of it and still says so, and leaving it again makes a wide empty strip.
// So when the page is already short of the screen's long side by that much,
// <html> gets data-page-inset, and --safe-left and --safe-right are 0. Never in
// Safari or from the Home Screen: a new tab's width is wrong there at first.
if (typeof window !== "undefined" && /iPhone/.test(navigator.userAgent) && !window.__shadcnPageInset &&
  !navigator.standalone && !/ Version\/[\d.]+ .*Safari\//.test(navigator.userAgent)) {
  window.__shadcnPageInset = true
  const inset = () => {
    const root = document.documentElement
    root.removeAttribute("data-page-inset")
    const style = getComputedStyle(root)
    const px = (side) => parseFloat(style.getPropertyValue("--safe-" + side)) || 0
    const cut = Math.max(px("left"), px("right"))
    const wide = Math.max(screen.width, screen.height)
    root.toggleAttribute("data-page-inset", cut > 0 && window.innerWidth + cut <= wide + 1)
  }
  inset()
  window.addEventListener("resize", inset, { passive: true })
  // the styles may land after this script
  window.addEventListener("load", inset)
}

// A phone on its side: a `fill` page's list comes up to the whole screen as
// #main scrolls, and its rows scroll only from there. <html> has data-main-end
// while #main is at its end (on <html>, so a patch never drops it).
if (typeof window !== "undefined" && !window.__shadcnMainEnd) {
  window.__shadcnMainEnd = true
  const sync = () => {
    const main = document.getElementById("main")
    document.documentElement.toggleAttribute("data-main-end",
      !!main && main.scrollTop + main.clientHeight >= main.scrollHeight - 2)
  }
  // scroll doesn't bubble: listen in the capture phase
  document.addEventListener("scroll", (e) => { if (e.target.id === "main") sync() }, { capture: true, passive: true })
  for (const on of ["load", "resize", "phx:page-loading-stop"]) window.addEventListener(on, () => requestAnimationFrame(sync), { passive: true })
}

// App shell's dock: the highlight under the current button moves as an iPhone
// app's tab bar does, on two springs (where it is, and how far it's lifted).
//   - A finger on the dock lifts it into a small lens and it follows the
//     finger; letting go presses the button under it. A tap slides it there.
//   - It stretches with its speed, and lands with a slight overshoot.
//   - It goes on the tap, not when the page lands: a page that loads replaces
//     the dock mid-slide, so the springs live here and the new dock picks them up.
//   - A page with no button of its own there slides one in after the others,
//     and they make room for it; on the way out they close up again. Each page's
//     dock is a new one, so it starts from where the last one's buttons were.
//   - A button that opens something keeps it until that closes; then it slides
//     back to the page's own button. No page to show fades it out.
//   - The button it's over has data-under: its icon fills in before the page lands.
//   - Reduced motion: it moves without the slide or the lift.
if (typeof window !== "undefined" && !window.__shadcnDock) {
  window.__shadcnDock = true
  const spring = (at) => ({ at, to: at, v: 0 })
  const x = spring(0), w = spring(0), lift = spring(0)
  let placed = false // has been put under a button once
  let shown = false
  let drag = null // a finger on the dock: {id, x, moved}
  let under = null // the id of the button it's on, until the page says
  let running = false
  let last = 0
  let loading = false
  let timer = null
  const dock = () => document.querySelector(".app-shell-dock")
  const mark = (nav) => nav && nav.querySelector(":scope > .app-shell-dock-highlight")
  const items = (nav) => [...nav.children].filter((c) => c !== mark(nav) && c.offsetWidth)
  const still = () => matchMedia("(prefers-reduced-motion: reduce)").matches
  const usable = (item) => item && item.getAttribute("aria-disabled") !== "true"
  const open = () => document.querySelector("dialog[open], [popover]:popover-open:not([data-sonner-toaster])")

  function paint() {
    const el = mark(dock())
    if (!el) return
    if (!el.hasAttribute("data-ready")) {
      // a new page's dock has it there at once; its fade is for coming and going
      el.style.transition = "none"
      requestAnimationFrame(() => requestAnimationFrame(() => { el.style.transition = "" }))
    }
    const pull = Math.min(Math.abs(x.v) / 5200, 0.22)
    const size = 1 + lift.at * 0.13
    el.style.width = w.at + "px"
    el.style.transform = `translateX(${x.at}px) scale(${size * (1 + pull)}, ${size * (1 - pull * 0.45)})`
    el.style.setProperty("--dock-lift", lift.at.toFixed(3))
    el.toggleAttribute("data-on", shown)
    el.setAttribute("data-ready", "")
  }
  function ease(s, k, c, dt) {
    s.v += (-k * (s.at - s.to) - c * s.v) * dt
    s.at += s.v * dt
  }
  const rested = (s, near, slow) => Math.abs(s.at - s.to) < near && Math.abs(s.v) < slow
  function rest() {
    for (const s of [x, w, lift]) { s.at = s.to; s.v = 0 }
  }
  function step(now) {
    const dt = Math.min(Math.max(now - last, 0) / 1000, 0.032) / 4
    last = now
    for (let i = 0; i < 4; i++) {
      // tight to a finger; looser once let go, for the overshoot
      if (drag) ease(x, 900, 52, dt)
      else ease(x, 330, 27, dt)
      ease(w, 420, 38, dt)
      ease(lift, 420, 30, dt)
    }
    if (!drag && rested(x, 0.2, 4) && rested(w, 0.2, 4) && rested(lift, 0.004, 0.05)) {
      rest()
      running = false
    } else requestAnimationFrame(step)
    paint()
  }
  function run() {
    if (still()) { lift.to = 0; rest(); return paint() }
    if (running) return
    running = true
    last = performance.now()
    requestAnimationFrame(step)
  }
  function over(nav, item) {
    under = item ? item.id : null
    items(nav).forEach((i) => i.toggleAttribute("data-under", i === item))
  }
  function moveTo(item, jump) {
    if (!item.offsetWidth) return
    x.to = item.offsetLeft
    w.to = item.offsetWidth
    if (jump || !placed || !shown) { x.at = x.to; w.at = w.to; x.v = w.v = 0 }
    placed = shown = true
    if (jump) { rest(); paint() } else run()
  }
  function settle(jump) {
    clearTimeout(timer)
    const nav = dock()
    if (!mark(nav) || drag) return
    over(nav, null)
    lift.to = 0
    const item = items(nav).find((i) => i.matches(".dock-active"))
    if (item) moveTo(item, jump === true)
    else { shown = false; run(); paint() }
  }
  // what a tap opened decides: the page it goes to, or the dialog's closing
  const settleSoon = () => {
    clearTimeout(timer)
    timer = setTimeout(() => { if (!loading && !open()) settle() }, 600)
  }

  const itemAt = (nav, at) => items(nav).find((c) => {
    const r = c.getBoundingClientRect()
    return at >= r.left && at < r.right
  })
  function follow(nav, at) {
    const r = nav.getBoundingClientRect()
    const all = items(nav)
    const item = itemAt(nav, at) || (at < r.left + r.width / 2 ? all[0] : all[all.length - 1])
    if (!item) return
    w.to = item.offsetWidth
    x.to = Math.max(4, Math.min(r.width - w.to - 4, at - r.left - w.to / 2))
    if (!shown) { x.at = x.to; w.at = w.to; x.v = w.v = 0 }
    placed = shown = true
    lift.to = 1
    over(nav, usable(item) ? item : null)
    run()
  }
  let skipClick = 0
  window.addEventListener("click", (e) => {
    const item = e.target instanceof Element && e.target.closest(".app-shell-dock > *")
    if (!item) return
    if (e.isTrusted && performance.now() < skipClick) {
      // the press a drag began with: the button it ended on was pressed instead
      e.preventDefault()
      e.stopImmediatePropagation()
      return
    }
    if (!usable(item)) return
    over(item.parentElement, item)
    moveTo(item)
    settleSoon()
  }, true)
  window.addEventListener("pointerdown", (e) => {
    const on = e.isPrimary && e.button === 0 && e.target instanceof Element && e.target.closest(".app-shell-dock > *")
    if (!on || !mark(dock())) return
    clearTimeout(timer)
    drag = { id: e.pointerId, x: e.clientX, moved: false }
    if (usable(on)) follow(dock(), e.clientX)
  }, { passive: true })
  window.addEventListener("pointermove", (e) => {
    if (!drag || e.pointerId !== drag.id) return
    if (!drag.moved && Math.abs(e.clientX - drag.x) < 10) return
    drag.moved = true
    const nav = dock()
    if (nav) follow(nav, e.clientX)
  }, { passive: true })
  const drop = (e) => {
    if (!drag || e.pointerId !== drag.id) return
    const { moved } = drag
    drag = null
    lift.to = 0
    const nav = dock()
    if (!nav) return
    if (!moved && e.type === "pointerup") { run(); return settleSoon() } // its click comes next
    skipClick = performance.now() + 80
    const r = nav.getBoundingClientRect()
    const on = e.type === "pointerup" && e.clientY > r.top - 24 && e.clientY < r.bottom + 24
    const item = on && itemAt(nav, e.clientX)
    if (usable(item) && !(item.matches(".dock-active") && item.matches("a"))) item.click()
    else settle()
  }
  window.addEventListener("pointerup", drop)
  window.addEventListener("pointercancel", drop)
  // a link in the dock isn't dragged out of it
  window.addEventListener("dragstart", (e) => {
    if (e.target instanceof Element && e.target.closest(".app-shell-dock")) e.preventDefault()
  })

  window.addEventListener("phx:page-loading-start", () => { loading = true })
  window.addEventListener("phx:page-loading-stop", () => {
    loading = false
    // the same dock, patched: its buttons may have changed
    if (mark(dock())) reseat(dock())
    if (!open()) requestAnimationFrame(() => settle())
  })
  // neither bubbles: listen in the capture phase
  document.addEventListener("close", () => { if (!loading && !open()) settle() }, true)
  document.addEventListener("toggle", (e) => {
    if (e.target instanceof HTMLElement && e.target.popover !== null && e.newState === "closed" && !loading && !open()) settle()
  }, true)
  // turned while another app was in front: nothing was drawn meanwhile
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState !== "visible") return
    running = false
    drag = null
    requestAnimationFrame(() => { if (!loading && !open()) settle(true) })
  })
  window.addEventListener("resize", () => {
    settle(true)
    if (mark(dock())) reseat(dock(), true)
  }, { passive: true })

  // where each button's middle was; a new one comes in from the end
  let seats = new Map()
  function reseat(nav, jump) {
    const was = seats
    seats = new Map(items(nav).map((i) => [i.id, i.offsetLeft + i.offsetWidth / 2]))
    if (jump || !was.size || still()) return
    const ease = { duration: 380, easing: "cubic-bezier(0.22, 1, 0.36, 1)" }
    for (const i of items(nav)) {
      const from = was.get(i.id)
      if (from === undefined) i.animate([{ opacity: 0, transform: "translateX(2rem) scale(0.85)" }, { opacity: 1, transform: "none" }], ease)
      else if (Math.abs(from - seats.get(i.id)) > 0.5) i.animate([{ transform: `translateX(${from - seats.get(i.id)}px)` }, { transform: "none" }], ease)
    }
  }

  const newDock = () => {
    const nav = dock()
    if (!nav || nav.__sdDock || !mark(nav)) return
    nav.__sdDock = true
    // turned, or a button came or went: whatever it was measured at before
    if (typeof ResizeObserver !== "undefined") {
      new ResizeObserver(() => {
        if (drag || loading || open()) return
        const item = items(nav).find((i) => i.matches(".dock-active"))
        if (item && (Math.abs(x.to - item.offsetLeft) > 1 || Math.abs(w.to - item.offsetWidth) > 1)) settle(true)
      }).observe(nav)
    }
    reseat(nav)
    if (!placed) return settle(true)
    drag = null
    lift.to = 0
    const item = under && items(nav).find((i) => i.id === under)
    if (loading && item) over(nav, item) // on its way to this button already
    else if (!loading) settle()
    paint()
    run()
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", newDock)
  else newDock()
  if (typeof MutationObserver !== "undefined") {
    new MutationObserver(() => { if (document.readyState !== "loading") newDock() })
      .observe(document.documentElement, { childList: true, subtree: true })
  }
}

// The part of the page above an open keyboard, for what fills a phone's screen
// (<.command>, a dialog or sheet with phone="full"): an iPhone's 100dvh doesn't
// count the keyboard. --visual-top is how far the iPhone has slid the page up
// behind it, so the dialog's header and actions stay on screen even then.
if (typeof window !== "undefined" && window.visualViewport && !window.__shadcnVisualHeight) {
  window.__shadcnVisualHeight = true
  const vv = window.visualViewport
  const phone = window.matchMedia("(width < 40rem), (height < 31.25rem) and (pointer: coarse)")
  const phoneField = (el) =>
    phone.matches && el?.matches?.("input, textarea") && el.closest("dialog.phone-full") ? el : null
  const reveal = (field) => field?.isConnected && field.scrollIntoView({ block: "nearest" })
  // an iPhone's innerHeight shrinks as the page slides up behind the keyboard;
  // the document's own height doesn't
  const full = () => Math.max(window.innerHeight, document.documentElement.clientHeight)
  const measure = (e) => {
    const keyboard = vv.scale === 1 && full() - vv.height > 120
    const style = document.documentElement.style
    if (keyboard) {
      style.setProperty("--visual-height", vv.height + "px")
      style.setProperty("--visual-top", Math.max(0, vv.offsetTop) + "px")
      style.setProperty("--safe-bottom", "0px")
      if (e?.type === "resize") reveal(phoneField(document.activeElement))
    } else {
      for (const name of ["--visual-height", "--visual-top", "--safe-bottom"]) style.removeProperty(name)
    }
  }
  vv.addEventListener("resize", measure, { passive: true })
  vv.addEventListener("scroll", measure, { passive: true })
  // An iPhone slides the whole page up to a low field as it's focused, before
  // the dialog has made room. For that one frame the field is out of the way, so
  // there is nothing to slide to; then the dialog's own body scrolls to it.
  const types = ["button", "checkbox", "color", "file", "hidden", "radio", "range", "reset", "submit"]
  document.addEventListener("focusin", (e) => {
    const field = phoneField(e.target)
    if (!field || types.includes(field.type) || !window.matchMedia("(pointer: coarse)").matches) return
    const transform = field.style.transform
    field.style.transform = "translateY(-2000px)"
    requestAnimationFrame(() => {
      field.style.transform = transform
      requestAnimationFrame(() => reveal(field))
    })
  }, true)
}

// Dragging a search's results puts the keyboard away, as a phone's own search
// does. Over an open keyboard an iPhone often slides the whole screen instead
// of scrolling the list, and it's the results that are wanted by then.
if (typeof window !== "undefined" && !window.__shadcnSearchDrag) {
  window.__shadcnSearchDrag = true
  document.addEventListener("touchmove", (e) => {
    const field = document.activeElement
    if (e.target instanceof Element && e.target.closest("dialog.command-dialog [data-command-list]") &&
      field?.matches?.("[data-command-search]")) field.blur()
  }, { passive: true, capture: true })
}

// The shell's page never scrolls (#main does), but an iPhone can leave it slid
// up under the clock after it's turned with something open. Once the turn has
// settled, put it back, unless a keyboard is holding it there.
if (typeof window !== "undefined" && !window.__shadcnTurned) {
  window.__shadcnTurned = true
  window.matchMedia?.("(orientation: portrait)").addEventListener?.("change", () => {
    for (const ms of [50, 400]) setTimeout(() => {
      const vv = window.visualViewport
      const keyboard = vv && vv.scale === 1 && Math.max(window.innerHeight, document.documentElement.clientHeight) - vv.height > 120
      if (!keyboard && document.querySelector(".app-shell")) window.scrollTo(0, 0)
    }, ms)
  })
}

// Sign-in page (<.sign_in_page>): the development sign-in and its sections are
// <details data-sign-in-section="key">. Hiding one is remembered in this
// browser (localStorage "shadcn:sign-in-hidden", the hidden keys), so a
// developer can keep the page as production shows it. Restored when the page
// loads; dead views and LiveView alike, no hook.
const SIGN_IN_HIDDEN_KEY = "shadcn:sign-in-hidden"
function signInHidden() {
  try { return JSON.parse(localStorage.getItem(SIGN_IN_HIDDEN_KEY)) || [] } catch (_e) { return [] }
}
if (typeof window !== "undefined" && !window.__shadcnSignIn) {
  window.__shadcnSignIn = true
  const restore = () => {
    const hidden = signInHidden()
    if (hidden.length === 0) return
    document.querySelectorAll("details[data-sign-in-section]").forEach((d) => {
      if (hidden.includes(d.dataset.signInSection)) d.open = false
    })
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", restore)
  else restore()
  // toggle doesn't bubble: listen in the capture phase
  document.addEventListener("toggle", (e) => {
    const d = e.target
    if (!(d instanceof HTMLDetailsElement) || !d.dataset.signInSection) return
    const key = d.dataset.signInSection
    const hidden = signInHidden().filter((k) => k !== key)
    if (!d.open) hidden.push(key)
    try { localStorage.setItem(SIGN_IN_HIDDEN_KEY, JSON.stringify(hidden)) } catch (_e) { /* private mode */ }
  }, true)
}

// <.sticky_top> (and <.page_header>): data-stuck once its scroller has scrolled
// (the shell's #main, else the document), for the theme's bottom border and
// shadow. The component keeps the attribute across patches.
function initStickyTop(el) {
  if (el.__sdStickyTop) return el.__sdStickyTop
  const main = el.closest("#main")
  const target = main || window
  const sync = () => {
    const y = main ? main.scrollTop : (document.scrollingElement || document.documentElement).scrollTop
    el.toggleAttribute("data-stuck", y > 0)
  }
  target.addEventListener("scroll", sync, { passive: true })
  sync()
  el.__sdStickyTop = {
    refresh() { sync() },
    destroy() { target.removeEventListener("scroll", sync); delete el.__sdStickyTop },
  }
  return el.__sdStickyTop
}

// <.page_header>'s breadcrumb: Esc clicks its back crumb ([data-back]) - outside
// fields, pickers, menus and toasts, and not while a dialog is open (Esc
// closes those).
const KEEPS_ESC = FIELD + ", [data-select], [data-combobox], [data-datepicker], [data-daterange], " +
  "[data-timepicker], [data-tab-nav], [data-chip-row], [data-context-menu], [data-sonner-toaster], .dropdown"
function initPageBack(el) {
  if (el.__sdPageBack) return el.__sdPageBack
  const onKey = (e) => {
    if (e.key !== "Escape" || e.metaKey || e.ctrlKey || e.altKey || e.defaultPrevented) return
    if (el.dataset.escBack !== "true" || !el.isConnected) return
    if (document.querySelector("dialog[open], .modal-open")) return
    if (e.target instanceof Element && e.target.closest(KEEPS_ESC)) return
    const back = el.querySelector("[data-back]")
    if (back) back.click()
  }
  window.addEventListener("keydown", onKey)
  el.__sdPageBack = { destroy() { window.removeEventListener("keydown", onKey); delete el.__sdPageBack } }
  return el.__sdPageBack
}

// Sheet / drawer / dialog / alert dialog scroll edges: while content is
// scrolled under the header or footer, the <dialog> gets data-scroll-top /
// data-scroll-bottom and the theme draws a 1px line there. Bodies are found when their dialog opens (focus moves
// into it on showModal, whichever way it was opened) and then watched with a
// ResizeObserver - on the body (open, viewport) and its content wrapper (a
// LiveView patch that grows or shrinks it) - plus one capturing scroll listener.
// The components keep both attributes across patches (JS.ignore_attributes).
const OVERLAY_BODY = ":scope > .sheet-body, :scope > .drawer-body, :scope > .modal-box > .dialog-body, :scope > .modal-box > .alert-dialog-body"
const SCROLL_BODY = ".sheet-body, .drawer-body, .dialog-body, .alert-dialog-body"
function syncScrollEdges(body) {
  const d = body.closest("dialog")
  if (!d) return
  const top = body.scrollTop > 0.5
  const bottom = body.scrollHeight - body.clientHeight - body.scrollTop > 1
  if (d.hasAttribute("data-scroll-top") !== top) d.toggleAttribute("data-scroll-top", top)
  if (d.hasAttribute("data-scroll-bottom") !== bottom) d.toggleAttribute("data-scroll-bottom", bottom)
}
if (typeof window !== "undefined" && !window.__shadcnScrollEdges) {
  window.__shadcnScrollEdges = true
  const watched = new WeakSet()
  const ro = typeof ResizeObserver !== "undefined"
    ? new ResizeObserver((entries) => {
        for (const e of entries) {
          const body = e.target.matches(SCROLL_BODY) ? e.target : e.target.parentElement
          if (body) syncScrollEdges(body)
        }
      })
    : null
  const watch = (d) => {
    const body = d && d.querySelector(OVERLAY_BODY)
    if (!body) return
    syncScrollEdges(body)
    if (!ro) return
    if (!watched.has(body)) { watched.add(body); ro.observe(body) }
    const content = body.firstElementChild
    if (content && !watched.has(content)) { watched.add(content); ro.observe(content) }
  }
  const dialogOf = (el) => el instanceof Element && el.closest("dialog.sheet, dialog.drawer-bottom, dialog.modal")
  document.addEventListener("focusin", (e) => watch(dialogOf(e.target)))
  document.addEventListener("toggle", (e) => watch(dialogOf(e.target)), true)
  window.addEventListener("shadcn:show-modal", (e) => watch(dialogOf(e.target)))
  window.addEventListener("shadcn:show-dialog", (e) => watch(dialogOf(e.target)))
  document.addEventListener("scroll", (e) => {
    const t = e.target
    if (t instanceof Element && t.matches(SCROLL_BODY)) syncScrollEdges(t)
  }, { capture: true, passive: true })
}

// Panels leave as they came, in every browser. A dialog or popover that closes
// drops out of the browser's top layer, and only the CSS property `overlay`
// keeps it there while it slides away. Safari (so every browser on an iPhone)
// doesn't have it: there the panel was gone at once. So there a copy takes its
// place, for the time it takes to slide or fade out: inert, unnamed, hidden
// from screen readers, outside the LiveView, and on top from the first frame.
// Any way of closing gets it, since it goes by `open` going away: a button,
// the backdrop, Esc, a drag, the server. A phone's open panel that the server
// removes altogether (`:if`) gets it in every browser.
const LEAVES = "dialog.sheet, dialog.drawer-bottom, dialog.command-dialog, dialog.modal"
if (typeof window !== "undefined" && typeof MutationObserver !== "undefined" && window.CSS && !window.__shadcnLeaving) {
  window.__shadcnLeaving = true
  const stays = CSS.supports("overlay", "auto") // the stylesheet does it
  const copies = new WeakMap()
  // a closed panel has no scroll position left to read, so it's kept as it goes
  const places = new WeakMap()
  document.addEventListener("scroll", (e) => {
    const t = e.target
    if (t instanceof Element && t.closest("dialog, .command-menu-panel")) places.set(t, [t.scrollLeft, t.scrollTop])
  }, { capture: true, passive: true })
  const plain = (el) => {
    for (const { name } of [...el.attributes]) {
      if (/^(id|name|form|for|autofocus|popover|open|data-show|data-command-menu)$|^phx-|^data-phx-/.test(name)) el.removeAttribute(name)
    }
  }
  const leave = (d) => {
    if (typeof d.showPopover !== "function" || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return
    const copy = d.cloneNode(true)
    const [was, now] = [d.querySelectorAll("*"), copy.querySelectorAll("*")]
    const scrolled = []
    was.forEach((el, i) => {
      if (places.has(el)) scrolled.push([now[i], ...places.get(el)])
      if (el instanceof HTMLSelectElement) now[i].selectedIndex = el.selectedIndex
    })
    if (places.has(d)) scrolled.push([copy, ...places.get(d)])
    plain(copy)
    now.forEach(plain)
    copy.setAttribute("popover", "manual")
    copy.setAttribute("data-leaving", "")
    copy.setAttribute("aria-hidden", "true")
    copy.inert = true // or showing it would take the focus
    copy.style.transition = "none"
    copy.style.translate = ""
    const modal = d.matches(".modal")
    if (modal) copy.classList.add("modal-open")
    // a dragged drawer leaves from where the finger let go, at its speed
    const { by = 0, shown = 1, ms = 300 } = d.__sdLetGo || {}
    copy.style.setProperty("--leave-speed", `${ms}ms`)
    copy.style.setProperty("--leave-shown", String(shown))
    copy.style.setProperty("--leave-from", `0 ${by}px`)

    if (copies.has(d)) copies.get(d)()
    const done = () => {
      clearTimeout(timer)
      copy.remove()
      if (copies.get(d) === done) { copies.delete(d); d.removeAttribute("data-left") }
    }
    const timer = setTimeout(done, ms + 20)
    copies.set(d, done)
    d.setAttribute("data-left", "") // the panel itself goes at once, under its copy
    document.body.append(copy)
    const show = () => {
      if (!copy.isConnected) return
      copy.showPopover()
      for (const [el, x, top] of scrolled) { el.scrollLeft = x; el.scrollTop = top }
    }
    // no popover can open while another is closing; then, before the next frame
    try { show() } catch { requestAnimationFrame(show) }
  }
  const phone = window.matchMedia("(width < 40rem), (height < 31.25rem) and (pointer: coarse)")
  // (an observer runs before the next frame is drawn)
  new MutationObserver((records) => {
    for (const r of records) {
      if (r.type === "attributes") {
        const d = r.target
        if (stays || !d.matches(LEAVES)) continue
        if (d.hasAttribute("open")) copies.has(d) && copies.get(d)()
        else if (r.oldValue !== null && d.isConnected && !copies.has(d)) leave(d)
      } else if (!stays || phone.matches) {
        r.removedNodes.forEach((n) => {
          if (n.nodeType !== 1 || n.isConnected) return
          for (const d of [n, ...n.querySelectorAll("dialog[open]")]) if (d.matches("dialog[open]") && d.matches(LEAVES)) leave(d)
        })
      }
    }
  }).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["open"], attributeOldValue: true })
  if (!stays) {
    document.addEventListener("beforetoggle", (e) => {
      const p = e.target
      if (!(p instanceof Element) || !p.matches(".command-menu-panel") || p.hasAttribute("data-leaving")) return
      if (e.newState === "closed") leave(p)
      else if (copies.has(p)) copies.get(p)()
    }, true)
  }
}

// On a touch screen, a tap beside an open drawer, picker or menu closes it and
// does nothing else, as on a phone's own: a popover lets the tap through to
// what's behind it, backdrop or not. So does a panel that is still on its way
// out. (The lists of a <.select> or <.combobox> don't: the next field of a form
// stays one tap away. A modal <dialog> keeps its taps to itself.)
if (typeof window !== "undefined" && !window.__shadcnTapBeside) {
  window.__shadcnTapBeside = true
  const MENUS = ".tab-nav-menu, .chip-row-panel"
  const OPEN = '.command-menu-panel:popover-open, :is(.tab-nav-menu, .chip-row-panel):popover-open, [popover="auto"]:popover-open, [popover=""]:popover-open'
  const SLIDES = "dialog.sheet, dialog.drawer-bottom, dialog.modal, dialog.command-dialog, .command-menu-panel"
  let slidingUntil = 0
  let swallow = false
  const slides = (e) => {
    const d = e.target
    if (d instanceof Element && d.matches(SLIDES) && (e.type === "close" || e.newState === "closed")) slidingUntil = performance.now() + 300
  }
  document.addEventListener("close", slides, true)
  document.addEventListener("beforetoggle", slides, true)
  window.addEventListener("pointerdown", (e) => {
    swallow = false
    if (e.pointerType !== "touch" || !(e.target instanceof Element)) return
    const t = e.target
    // (a dialog opened meanwhile has its own taps)
    if (performance.now() < slidingUntil && !t.closest("dialog[open], :popover-open")) { swallow = true; return }
    let panels = []
    try { panels = [...document.querySelectorAll(OPEN)] } catch { return } // no popovers here
    const menu = document.activeElement && document.activeElement.closest(".dropdown:not(.dropdown-hover)")
    if (menu && !menu.contains(t)) {
      const content = menu.querySelector(":scope > .dropdown-content")
      if (content && getComputedStyle(content).visibility === "visible") { swallow = true; document.activeElement.blur() }
    }
    // (a More or +N button closes its own menu)
    if (t.closest("[data-tab-nav-trigger], [data-chip-row-trigger]") && panels.every((p) => p.matches(MENUS))) return
    if (panels.length && !panels.some((p) => p.contains(t))) swallow = true
  }, true)
  for (const type of ["mousedown", "mouseup", "click"]) {
    window.addEventListener(type, (e) => {
      if (!swallow || !e.isTrusted) return
      e.preventDefault()
      e.stopImmediatePropagation()
      if (type !== "click") return
      swallow = false
      // what closes on a click anywhere else still hears one, on nothing
      document.body.dispatchEvent(new MouseEvent("click", { bubbles: true, detail: 1 }))
    }, true)
  }
}

// Dragging a bottom drawer closed, as a native sheet does: <.drawer>, a phone's
// <.sheet> (one that fills the screen has its close button instead), the app
// shell's Menu sheet and <.command_menu>'s drawer (or an app's own popover
// wearing .command-menu-panel). It follows the finger 1:1 and the backdrop
// lightens with it; let go after a downward flick, or past a third of its
// height, and it closes the way a tap on the backdrop would (so `on_close`
// runs). Otherwise it settles back.
//
//   - A finger can start anywhere on the drawer. Over something that scrolls,
//     only when that is at its top; a sideways or upward start is never a drag.
//     A mouse drags by the handle alone.
//   - Everything is set inline and cleared after: a LiveView patch in the
//     middle that drops the styles costs a frame, the next move sets them.
//   - The touchmove listener has to be on the drawer before the touch starts
//     (Safari ignores preventDefault from one added during it) and can't be
//     passive, so it's on open drawers only, never the page.
const DRAG_DRAWER = "dialog.drawer-bottom, dialog.sheet:not(.phone-full), .command-menu-panel"
const PHONE = "(width < 40rem), (height < 31.25rem) and (pointer: coarse)" // where a sheet is a drawer
const DRAG_HANDLE = ".drawer-handle, .app-shell-handle, .command-menu-handle"
const DRAG_CLOSE_AT = 1 / 3 // of the drawer's height
const DRAG_FLICK = 0.4 // px a ms
const DRAG_EASE = "cubic-bezier(0.32, 0.72, 0, 1)" // an iOS sheet's
if (typeof window !== "undefined" && !window.__shadcnDrawerDrag) {
  window.__shadcnDrawerDrag = true
  const wired = new WeakSet()
  const settling = new WeakMap()
  let drag = null

  const isOpen = (d) => d instanceof HTMLDialogElement
    ? d.open && (!d.matches(".sheet") || window.matchMedia(PHONE).matches)
    : d.getAttribute("data-mode") === "drawer" && d.matches(":popover-open")
  // the drawer a press is in; not one behind a dialog or picker opened from it
  const drawerOf = (t) => {
    const d = t instanceof Element && t.closest("dialog, [popover]")
    return d && d.matches(DRAG_DRAWER) && isOpen(d) ? d : null
  }
  // what's under the finger has its own use for a pull down
  const taken = (t, d) => {
    if (t.closest("input[type=range]")) return true
    const sel = window.getSelection()
    if (sel && !sel.isCollapsed && d.contains(sel.anchorNode)) return true
    for (let n = t; n; n = n.parentElement) {
      const css = getComputedStyle(n)
      if (css.touchAction === "none") return true
      if (n.scrollTop !== 0 && /auto|scroll/.test(css.overflowY)) return true
      if (n === d) return false
    }
    return true
  }
  const clear = (d) => {
    clearTimeout(settling.get(d))
    settling.delete(d)
    d.style.transition = d.style.translate = ""
    d.style.removeProperty("--drawer-shown")
    d.style.removeProperty("--drawer-speed")
  }
  const start = (d, target, x, y, time) => {
    // caught while it's still sliding: from where it is, not from the top
    const moving = d.getAnimations().length > 0
    drag = { d, target, x, y, from: moving ? Math.max(0, d.getBoundingClientRect().top - d.offsetTop) : 0, by: 0, on: false, points: [{ y, time }] }
  }
  const begin = (y) => {
    clearTimeout(settling.get(drag.d))
    drag.on = true
    drag.y = y
    drag.height = drag.d.offsetHeight
  }
  const follow = (y, time) => {
    const { d, height } = drag
    drag.by = Math.min(height, Math.max(0, drag.from + y - drag.y))
    // the last 50ms, so a change of direction counts, and always the one before:
    // a slow phone sends few moves
    drag.points = [...drag.points.filter((p, i, all) => time - p.time < 50 || i === all.length - 1), { y, time }]
    d.style.transition = "none"
    d.style.translate = `0 ${drag.by}px`
    d.style.setProperty("--drawer-shown", String(1 - drag.by / height))
    d.style.setProperty("--drawer-speed", "0s")
  }
  const shut = (d) => {
    if (d instanceof HTMLDialogElement) return d.close()
    const menu = d.closest("[data-command-menu]")
    menu && menu.__sdCommandMenu ? menu.__sdCommandMenu.close(false) : d.hidePopover()
  }
  const release = (time, canceled) => {
    const { d, on, by, height, points } = drag
    drag = null
    if (!on) return
    // held still before letting go is no flick
    const [a, b] = [points[0], points[points.length - 1]]
    const speed = time - b.time < 100 && b.time > a.time ? (b.y - a.y) / (b.time - a.time) : 0
    const closes = !canceled && by > 0 && (speed > DRAG_FLICK || (speed > -DRAG_FLICK && by > height * DRAG_CLOSE_AT))
    // a fast flick finishes at about its own speed
    const left = closes ? height - by : by
    const ms = window.matchMedia("(prefers-reduced-motion: reduce)").matches
      ? 0
      : Math.round(Math.min(300, Math.max(120, closes && speed > 0 ? (2 * left) / speed : 300)))
    d.style.transition = ["translate", "overlay", "display"]
      .map((p) => `${p} ${ms}ms ${p === "translate" ? DRAG_EASE : "allow-discrete"}`).join(", ")
    d.style.translate = ""
    d.style.removeProperty("--drawer-shown")
    d.style.setProperty("--drawer-speed", `${ms}ms`)
    settling.set(d, setTimeout(() => clear(d), ms + 50))
    if (closes && isOpen(d)) {
      d.__sdLetGo = { by, shown: 1 - by / height, ms }
      shut(d)
      queueMicrotask(() => { d.__sdLetGo = null }) // (after its closing has read it: see "Panels leave as they came")
    }
  }

  const onTouchMove = (e) => {
    if (!drag) return
    if (e.touches.length > 1) return release(e.timeStamp, true)
    const { clientX: x, clientY: y } = e.touches[0]
    if (!drag.on) {
      const dx = Math.abs(x - drag.x)
      const dy = y - drag.y
      if (dx === 0 && dy === 0) return
      // the page has the gesture already, or it isn't a pull down
      if (!e.cancelable || e.defaultPrevented || dy <= dx || taken(drag.target, drag.d)) { drag = null; return }
      begin(drag.y)
    }
    if (e.cancelable) e.preventDefault()
    follow(y, e.timeStamp)
  }
  const wire = (d) => {
    if (!d || wired.has(d)) return
    wired.add(d)
    d.addEventListener("touchmove", onTouchMove, { passive: false })
  }
  const wireOpen = (e) => {
    const d = e.target instanceof Element && e.target.closest(DRAG_DRAWER)
    if (d) wire(d)
  }
  // whichever way it was opened, one of these comes before the first touch
  for (const type of ["toggle", "focusin", "shadcn:show-modal", "shadcn:show-dialog"]) window.addEventListener(type, wireOpen, true)

  document.addEventListener("touchstart", (e) => {
    if (drag) return release(e.timeStamp, true)
    const d = e.touches.length === 1 && drawerOf(e.target)
    if (!d) return
    wire(d)
    const target = e.target
    start(d, target, e.touches[0].clientX, e.touches[0].clientY, e.timeStamp)
    // on the target itself: it still hears them once a patch has removed it
    const end = (ev) => {
      target.removeEventListener("touchend", end)
      target.removeEventListener("touchcancel", end)
      if (drag && drag.target === target) release(ev.timeStamp, ev.type === "touchcancel")
    }
    target.addEventListener("touchend", end)
    target.addEventListener("touchcancel", end)
  }, { capture: true, passive: true })

  document.addEventListener("pointerdown", (e) => {
    if (e.pointerType === "touch" || e.button !== 0 || !(e.target instanceof Element) || !e.target.matches(DRAG_HANDLE)) return
    const d = drawerOf(e.target)
    if (!d) return
    e.preventDefault() // no text selected on the way
    start(d, e.target, e.clientX, e.clientY, e.timeStamp)
    const move = (ev) => {
      if (!drag) return
      if (!drag.on && ev.clientY === drag.y) return
      if (!drag.on) begin(drag.y)
      follow(ev.clientY, ev.timeStamp)
    }
    const up = (ev) => {
      window.removeEventListener("pointermove", move)
      window.removeEventListener("pointerup", up)
      window.removeEventListener("pointercancel", up)
      if (!drag) return
      if (drag.on) {
        // the click that ends a drag isn't one on the backdrop
        const stop = (c) => { c.preventDefault(); c.stopPropagation() }
        window.addEventListener("click", stop, { capture: true, once: true })
        setTimeout(() => window.removeEventListener("click", stop, true), 0)
      }
      release(ev.timeStamp, ev.type === "pointercancel")
    }
    window.addEventListener("pointermove", move)
    window.addEventListener("pointerup", up)
    window.addEventListener("pointercancel", up)
  })
}

// <.reveal>: `<button data-reveal-toggle="id">` opens/closes the reveal with that
// id (flips its data-open, mirrors aria-expanded on every toggle for it). One
// delegated listener, so it is CSP-safe and works in dead views and LiveView.
if (typeof window !== "undefined" && !window.__shadcnRevealToggle) {
  window.__shadcnRevealToggle = true
  document.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-reveal-toggle]")
    const el = btn && document.getElementById(btn.dataset.revealToggle)
    if (!el) return
    const open = !el.hasAttribute("data-open")
    el.toggleAttribute("data-open", open)
    document.querySelectorAll("[data-reveal-toggle]").forEach((b) => {
      if (b.dataset.revealToggle !== el.id) return
      b.setAttribute("aria-expanded", String(open))
      if (!b.hasAttribute("aria-controls")) b.setAttribute("aria-controls", el.id)
    })
  })
}

// <.dropdown_menu close_on_select>: choosing an item closes the menu. The menu
// is open while focus is inside it (daisyUI :focus-within), so blur it. One
// delegated listener: CSP-safe, dead views and LiveView alike. Disabled items
// have pointer-events: none, so their clicks never land here.
if (typeof window !== "undefined" && !window.__shadcnDropdownClose) {
  window.__shadcnDropdownClose = true
  document.addEventListener("click", (e) => {
    const item = e.target instanceof Element && e.target.closest(".dropdown-content li > :is(a, button)")
    const menu = item && item.closest(".dropdown[data-close-on-select]")
    if (!menu || item.getAttribute("aria-disabled") === "true") return
    const active = document.activeElement
    if (active instanceof HTMLElement && menu.contains(active)) active.blur()
  })
}

// <.table_toolbar> on phones: Cancel beside the open search empties it, which
// shows the whole list again, and closes it. One delegated listener.
if (typeof window !== "undefined" && !window.__shadcnToolbarCancel) {
  window.__shadcnToolbarCancel = true
  document.addEventListener("click", (e) => {
    const btn = e.target instanceof Element && e.target.closest("[data-toolbar-cancel]")
    const input = btn && btn.parentElement.querySelector("input")
    if (!input) return
    if (input.value) {
      input.value = ""
      input.dispatchEvent(new Event("input", { bubbles: true }))
    }
    btn.blur()
    input.blur()
  })
}

// One search on phones (<.command everywhere="All of Atlas">). The shell's icon
// opens the search of the list on the page, when there is one; the switch under
// the box goes between that list and everywhere, and carries the words. Opened
// from a list, the command sits where the list's box was: `data-search-scoped` on
// <html>, where no LiveView patch takes it away.
const scopePhone = () => window.matchMedia("(width < 48rem)").matches
const listSearch = () => [...document.querySelectorAll(".app-shell-page .table-toolbar-search input")]
  .find((i) => i.parentElement.getClientRects().length)
const everywhereDialog = () => document.querySelector("dialog[data-command][data-everywhere]")
function searchThisList(dialog) {
  if (!dialog.matches?.("dialog[data-command][data-everywhere]") || dialog.open || !scopePhone()) return false
  const input = listSearch()
  if (!input) {
    document.documentElement.removeAttribute("data-search-scoped") // a list just left
    return false
  }
  input.focus()
  return true
}
// `words` typed already; `keyboard` false leaves the phone's keyboard away
function searchEverywhere(dialog, words, keyboard) {
  const input = listSearch()
  const bar = input && input.closest(".table-toolbar")
  dialog.__sdSeed = { words, keyboard }
  if (bar) {
    const box = input.parentElement.getBoundingClientRect()
    // out of sight until it's used (back from a result): the line it opens on
    const line = bar.querySelector(".table-toolbar-tools").getBoundingClientRect()
    const root = document.documentElement
    clearTimeout(root.__sdScoped)
    root.style.setProperty("--search-top", `${Math.max(0, line.top)}px`)
    if (box.width > 100) root.style.setProperty("--search-end", `${root.clientWidth - box.right}px`)
    dialog.querySelector('[data-scope="list"]').textContent = bar.querySelector('[data-scope="list"]').textContent
    // and its switch where the list's is
    const scope = bar.querySelector(".search-scope").getBoundingClientRect()
    const gap = scope.top - box.bottom
    root.style.setProperty("--search-gap", scope.height && gap > 0 && gap < 32 ? `${gap}px` : "0.75rem")
    root.setAttribute("data-search-scoped", "")
  }
  // showModal would put the cursor, and the keyboard, in the box
  const row = dialog.querySelector("[data-command-search]").parentElement
  row.inert = !keyboard
  dialog.showModal()
  row.inert = false
  // nor leave the focus on the switch or a result, which would wear its ring
  if (!keyboard) {
    dialog.tabIndex = -1
    dialog.focus()
  }
  hostToasts()
}
function setListSearch(input, words) {
  if (input.value === words) return
  input.value = words
  input.dispatchEvent(new Event("input", { bubbles: true }))
}
if (typeof window !== "undefined" && !window.__shadcnOneSearch) {
  window.__shadcnOneSearch = true
  // the stylesheet writes the name on every switch and empty list, so a patch
  // can't take it away
  const nameScopes = () => {
    const d = everywhereDialog()
    const name = d && d.dataset.everywhere
    if (!name) return
    const { style } = document.documentElement
    style.setProperty("--search-everywhere", JSON.stringify(name))
    style.setProperty("--search-everywhere-action", JSON.stringify(`Search ${name[0].toLowerCase()}${name.slice(1)}`))
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", nameScopes)
  else nameScopes()
  // the switch takes no focus, or the box would close before the tap lands
  document.addEventListener("mousedown", (e) => {
    if (e.target instanceof Element && e.target.closest("[data-search-scope]")) e.preventDefault()
  })
  const scoped = () => document.documentElement.hasAttribute("data-search-scoped")
  const closed = () => {
    // once its leaving copy (LEAVES, above) is gone: it goes at once, as the list takes its place
    const root = document.documentElement
    root.__sdScoped = setTimeout(() => root.removeAttribute("data-search-scoped"), 400)
  }
  document.addEventListener("click", (e) => {
    const t = e.target instanceof Element ? e.target : null
    const d = everywhereDialog()
    if (!t || !d) return
    const scope = t.closest("[data-scope]")
    const input = listSearch()
    if (!d.open && input && (t.closest("[data-search-everywhere]") || (scope && scope.dataset.scope === "everywhere"))) {
      searchEverywhere(d, input.value.trim(), document.activeElement === input)
    } else if (scope && d.open && scope.dataset.scope === "list" && input) {
      const field = d.querySelector("[data-command-search]")
      const typing = document.activeElement === field
      setListSearch(input, field.value.trim())
      d.close()
      // an empty box stays open only while it's in use
      if (typing || !input.value) input.focus()
      else input.blur()
    } else if (d.open && scoped() && t.closest(".command-cancel") && input) {
      // Cancel ends the search, whichever side it's on
      setListSearch(input, "")
      requestAnimationFrame(() => input.blur())
    }
  }, true)

  // Back from a result opens the results again. The words are kept on the page's
  // own entry in the browser's history, and go once the search is closed.
  const KEPT = "shadcnSearch"
  const keep = (words) => {
    const { [KEPT]: had, ...state } = history.state || {}
    if (words) history.replaceState({ ...state, [KEPT]: words }, "")
    else if (had) history.replaceState(state, "")
  }
  document.addEventListener("close", (e) => {
    const d = e.target
    if (!(d instanceof HTMLDialogElement) || !d.matches("[data-everywhere]")) return
    closed()
    if (d.__sdChose) d.__sdChose = false
    else keep(null)
  }, true)
  document.addEventListener("click", (e) => {
    const it = e.target instanceof Element && e.target.closest("dialog[data-everywhere] a[data-command-item]")
    if (!it || it.getAttribute("aria-disabled") === "true" || it.hasAttribute("data-confirm")) return
    if (!scopePhone() || e.metaKey || e.ctrlKey || e.shiftKey) return
    const d = it.closest("dialog")
    d.__sdChose = true
    keep(d.querySelector("[data-command-search]").value.trim())
  }, true)
  let back = null
  const reopen = () => {
    const words = back
    back = null
    const d = everywhereDialog()
    if (words && d && !d.open && scopePhone()) searchEverywhere(d, words, false)
  }
  window.addEventListener("popstate", (e) => { back = (e.state && e.state[KEPT]) || null })
  window.addEventListener("phx:page-loading-stop", () => {
    nameScopes()
    if (back) requestAnimationFrame(reopen)
  })
}

// A daisyUI .dropdown (<.dropdown_menu>, <.popover>) inside a <dialog> (a
// dialog, sheet or drawer): daisyUI shows its content while focus is inside
// (:focus-within), absolutely positioned, so the dialog's box clips it or
// scrolls to make room. There the content floats in the top layer instead
// (floatPanel), from the trigger: start-aligned, end-aligned for
// .dropdown-end. It closes when focus leaves, the trigger scrolls out of view
// or Esc is pressed (which leaves the dialog open). Outside dialogs dropdowns
// stay as daisyUI draws them.
if (typeof window !== "undefined" && !window.__shadcnDialogDropdowns) {
  window.__shadcnDialogDropdowns = true
  const dropdownOf = (n) => (n instanceof Element ? n.closest(".dropdown") : null)
  document.addEventListener("focusin", (e) => {
    const dd = dropdownOf(e.target)
    if (!dd || dd.classList.contains("dropdown-hover") || !dd.closest("dialog[open]")) return
    if (!dd.querySelector(":scope > .dropdown-content")) return
    if (!dd.__sdFloat) {
      dd.__sdFloat = floatPanel(dd, () => dd.querySelector(":scope > .dropdown-content"), () => dd.firstElementChild, {
        end: () => dd.classList.contains("dropdown-end"),
        escInside: true,
        onLost: () => {
          dd.__sdFloat.sync(false)
          const a = document.activeElement
          if (a instanceof HTMLElement && dd.contains(a)) a.blur()
        },
      })
    }
    dd.__sdFloat.sync(true)
  })
  document.addEventListener("focusout", (e) => {
    const dd = dropdownOf(e.target)
    if (!dd || !dd.__sdFloat) return
    if (e.relatedTarget instanceof Node && dd.contains(e.relatedTarget)) return
    dd.__sdFloat.sync(false)
  })
}

// ---- Alert dialog + styled confirmations -----------------------------------
// <.alert_dialog>: Cancel ([data-alert-dialog-cancel]) and the action
// ([data-alert-dialog-action], unless data-keep-open) close their dialog, with
// returnValue "cancel" / "confirm". One delegated listener on document, so it
// runs before LiveView's window listener sends the action's phx-click, and a
// link or submit button still navigates / submits. A backdrop click doesn't
// close an alert dialog (it has no .modal-backdrop, and the app shell's
// backdrop listener at the top skips it); Esc cancels natively. Focus lands
// on Cancel (autofocus) and the browser returns it to the opener on close.
if (typeof window !== "undefined" && !window.__shadcnAlertDialog) {
  window.__shadcnAlertDialog = true
  document.addEventListener("click", (e) => {
    const btn = e.target instanceof Element && e.target.closest("[data-alert-dialog-cancel], [data-alert-dialog-action]")
    const d = btn && btn.closest("dialog")
    if (!d || !d.open || btn.hasAttribute("data-keep-open")) return
    d.close(btn.hasAttribute("data-alert-dialog-action") ? "confirm" : "cancel")
  })
}

// confirmDialog(message, options) -> Promise<boolean>: asks in the package's
// own alert dialog (built once, appended to <body>, the same markup as
// <.alert_dialog>) and resolves true for the action, false for Cancel, Esc or
// any other close. Options: description (a muted line under the question),
// action (label, default "Continue"), cancel (default "Cancel"), variant
// ("destructive" for a btn-error action). Asking again while it's open
// answers the open question false.
//
//   import { confirmDialog } from "shadcn-daisyui"
//   if (await confirmDialog("Delete Q3 report?", { action: "Delete", variant: "destructive" })) …
const CONFIRM_ID = "shadcn-confirm"
const confirmDefaults = { action: "Continue", cancel: "Cancel" }
// The dialog keeps the resolver of the question on screen (__sdAnswer).
function confirmDialogEl() {
  let d = document.getElementById(CONFIRM_ID)
  if (d) return d
  const make = (tag, cls, attrs) => {
    const el = document.createElement(tag)
    if (cls) el.className = cls
    Object.entries(attrs || {}).forEach(([k, v]) => el.setAttribute(k, v))
    return el
  }
  d = make("dialog", "modal alert-dialog", { id: CONFIRM_ID, role: "alertdialog", "aria-labelledby": CONFIRM_ID + "-title" })
  const box = make("div", "modal-box")
  const header = make("div", "alert-dialog-header")
  header.append(
    make("h2", "alert-dialog-title", { id: CONFIRM_ID + "-title" }),
    make("p", "alert-dialog-description", { id: CONFIRM_ID + "-description" }),
  )
  const footer = make("div", "alert-dialog-footer")
  footer.append(
    make("button", "btn btn-outline", { type: "button", "data-alert-dialog-cancel": "", autofocus: "" }),
    make("button", "btn btn-primary", { type: "button", "data-alert-dialog-action": "" }),
  )
  box.append(header, footer)
  d.append(box, make("div", null, { "data-toast-host": "" }))
  // the answer is the returnValue the buttons close it with ("" for Esc); a
  // close event that lands after it was opened again is stale
  d.addEventListener("close", () => { if (!d.open) answerConfirm(d, d.returnValue === "confirm") })
  document.body.appendChild(d)
  return d
}
function answerConfirm(d, ok) {
  const answer = d.__sdAnswer
  d.__sdAnswer = null
  if (answer) answer(ok)
}
export function confirmDialog(message, options) {
  const o = Object.assign({}, confirmDefaults, options || {})
  const d = confirmDialogEl()
  // a question already open is superseded; one closed but not yet answered
  // (its close event pending) keeps the answer it was closed with
  if (d.__sdAnswer) answerConfirm(d, !d.open && d.returnValue === "confirm")
  d.querySelector(".alert-dialog-title").textContent = message == null ? "" : String(message)
  const desc = d.querySelector(".alert-dialog-description")
  desc.textContent = o.description || ""
  desc.hidden = !o.description
  o.description ? d.setAttribute("aria-describedby", desc.id) : d.removeAttribute("aria-describedby")
  const cancel = d.querySelector("[data-alert-dialog-cancel]")
  const action = d.querySelector("[data-alert-dialog-action]")
  cancel.textContent = o.cancel
  action.textContent = o.action
  action.className = "btn " + (o.variant === "destructive" ? "btn-error" : "btn-primary")
  return new Promise((resolve) => {
    d.__sdAnswer = resolve
    d.returnValue = ""
    openModal(d)
    cancel.focus()
  })
}

// initConfirmDialog(defaults): opt in to styled confirmations. A click on
// [data-confirm] (phoenix_html asks with window.confirm(); dropdown and
// command items' `confirm`, <.link data-confirm>, any button) is stopped in
// the capture phase, before phoenix_html or LiveView see it, and the message
// is asked with confirmDialog(). Cancel (or Esc) does nothing. The action
// replays the click on the same element, with the same modifier keys and its
// data-confirm lifted for that one click, so phx-click, data-method links,
// plain links and form submits run exactly as they would have after the
// browser's confirm(). A command palette item still closes its palette only
// once accepted: the replayed click is an ordinary item click.
//
// Per element: data-confirm-description, data-confirm-action (the action's
// label), data-confirm-cancel, data-confirm-variant ("destructive" or
// "default"; unset, a destructive element - data-variant="destructive",
// .btn-error, .text-destructive - gets a destructive action). `defaults`
// sets the labels for every confirmation ({ action: "Continue", cancel:
// "Cancel" }). CSP-safe (no inline handlers). Call it once in app.js:
//
//   import { Hooks, initConfirmDialog } from "shadcn-daisyui"
//   initConfirmDialog()
//
// or in a dead view: initShadcnDaisyui({ confirm: true }).
const CONFIRM_DESTRUCTIVE = '[data-variant="destructive"], .btn-error, .text-destructive'
function confirmOptions(el) {
  const d = el.dataset
  const variant = d.confirmVariant || (el.matches(CONFIRM_DESTRUCTIVE) ? "destructive" : "default")
  const o = { variant, description: d.confirmDescription }
  if (d.confirmAction) o.action = d.confirmAction
  if (d.confirmCancel) o.cancel = d.confirmCancel
  return o
}
function replayConfirmed(e, target, el) {
  // a LiveView patch may have replaced the element while the question was open
  if (!target.isConnected) target = el.isConnected ? el : (el.id && document.getElementById(el.id)) || null
  if (!target) return
  const lifted = []
  for (let n = target; n instanceof Element; n = n.parentElement) {
    if (n.hasAttribute("data-confirm")) { lifted.push([n, n.getAttribute("data-confirm")]); n.removeAttribute("data-confirm") }
  }
  try {
    target.dispatchEvent(new MouseEvent("click", {
      bubbles: true, cancelable: true, composed: true, view: window, detail: 0,
      ctrlKey: e.ctrlKey, shiftKey: e.shiftKey, altKey: e.altKey, metaKey: e.metaKey,
    }))
  } finally {
    lifted.forEach(([n, v]) => n.setAttribute("data-confirm", v))
  }
}
function onConfirmClick(e) {
  if (e.defaultPrevented) return
  const target = e.target instanceof Element ? e.target : null
  const el = target && target.closest("[data-confirm]")
  if (!el || el.getAttribute("aria-disabled") === "true") return
  e.preventDefault()
  e.stopImmediatePropagation()
  confirmDialog(el.getAttribute("data-confirm"), confirmOptions(el)).then((ok) => { if (ok) replayConfirmed(e, target, el) })
}
export function initConfirmDialog(defaults) {
  if (typeof window === "undefined") return
  Object.assign(confirmDefaults, defaults || {})
  if (window.__shadcnConfirm) return
  window.__shadcnConfirm = true
  window.addEventListener("click", onConfirmClick, true)
}

// ---- Sonner (toast) --------------------------------------------------------
// A dependency-free port of svelte-sonner 1.x - the toast shadcn-svelte ships -
// with shadcn's toaster setup (popover colours, lucide icons). Same markup,
// data attributes, timings and stylesheet as sonner, so it looks and moves the
// same: typed toasts, description, action / cancel buttons, promise toasts
// whose spinner morphs into the result, per-toast position, a collapsed stack
// that expands on hover/focus, pause-on-hover timers, swipe to dismiss toward
// the stack's edges, rich colours, invert, sonner's light/dark themes, custom
// icons, headless toasts, several toasters, and the Alt+T hotkey.
//
//   import { toast } from "shadcn-daisyui"
//   toast("Event has been created", { description: "Sunday at 9:00 AM", action: { label: "Undo", onClick: undo } })
//   toast("A new version is available", { action: { label: "Reload", reload: true } })   // reloads the page
//   toast.success("Saved")  ·  toast.error("Failed")  ·  toast.info(…)  ·  toast.warning(…)
//   const id = toast.loading("Uploading…"); toast.success("Uploaded", { id })
//   toast.promise(fetch("/api"), { loading: "Saving…", success: "Saved", error: "Could not save" })
//   toast.custom((id) => element)   // headless: your markup, no toast chrome
//   toast.dismiss(id)   // or toast.dismiss() for all  ·  toast.getActiveToasts()
//
// Render one <.toaster /> (ShadcnDaisyui.Components) in the root layout to set
// position and options; toast() creates a default bottom-right toaster if none
// exists. From LiveView: ShadcnDaisyui.Components.push_toast(socket, "Saved").

const TOAST_SVG = (paths, size = 16, stroke = 2) =>
  '<svg xmlns="http://www.w3.org/2000/svg" width="' + size + '" height="' + size + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="' + stroke + '" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + paths + "</svg>"
// shadcn's sonner icons (lucide circle-check, info, triangle-alert, octagon-x,
// loader-2); the loader spins through data-sonner-spin
const TOAST_ICONS = {
  success: TOAST_SVG('<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>'),
  info: TOAST_SVG('<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>'),
  warning: TOAST_SVG('<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/>'),
  error: TOAST_SVG('<path d="m15 9-6 6"/><path d="M2.586 16.726A2 2 0 0 1 2 15.312V8.688a2 2 0 0 1 .586-1.414l4.688-4.688A2 2 0 0 1 8.688 2h6.624a2 2 0 0 1 1.414.586l4.688 4.688A2 2 0 0 1 22 8.688v6.624a2 2 0 0 1-.586 1.414l-4.688 4.688a2 2 0 0 1-1.414.586H8.688a2 2 0 0 1-1.414-.586z"/><path d="m9 9 6 6"/>'),
  loading: TOAST_SVG('<path d="M21 12a9 9 0 1 1-6.219-8.56"/>').replace("<svg ", "<svg data-sonner-spin "),
  close: TOAST_SVG('<path d="M18 6 6 18"/><path d="m6 6 12 12"/>', 12, 1.5),
}
const TOAST_LIFETIME = 4000
const TOAST_GAP = 14
// sonner's TIME_BEFORE_UNMOUNT: the 400ms exit transition is cut off here
const TOAST_UNMOUNT_MS = 200
const SWIPE_THRESHOLD = 45
const SCALE_MULTIPLIER = 0.05

const sonner = { toasts: [], seq: 0, wired: false, layer: null, modals: [] }
const sonnerLists = new WeakMap() // <ol> -> { hover, interacting, focusWithin, lastFocused, mouse }

// <.toaster> renders a <section data-sonner-section> that only carries the
// options (and the LiveView hook); one with `data-toaster-id` is a named
// toaster that toasts reach with `toasterId`. The toasts live in a JS-owned
// <div popover="manual" data-sonner-layer> in the browser's top layer, so no
// z-index can cover them. An open modal <dialog> makes everything outside it
// inert (unclickable, unfocusable) - even a popover painted above it - so
// while a modal is open the layer moves INSIDE the topmost one (into its
// [data-toast-host], which is phx-update="ignore" so LiveView patches leave it
// alone) and is shown again, which also re-raises it above that modal.
function toasterSection(toasterId) {
  wireToasts()
  const sections = [...document.querySelectorAll("[data-sonner-section]")]
  let section = toasterId != null && sections.find((s) => s.dataset.toasterId === String(toasterId))
  section = section || sections.find((s) => !s.dataset.toasterId)
  if (!section) {
    section = document.createElement("section")
    section.setAttribute("data-sonner-section", "")
    section.hidden = true
    document.body.appendChild(section)
  }
  return section
}

function wireToasts() {
  if (sonner.wired || typeof document === "undefined") return
  sonner.wired = true
  document.addEventListener("keydown", (e) => {
    const lists = [...document.querySelectorAll("[data-sonner-toaster]")]
    const hit = lists.find((ol) => {
      const keys = toasterOptions(ol.dataset.toasterId).hotkey
      return keys.length > 0 && keys.every((k) => e[k] || e.code === k)
    })
    if (hit) {
      setHover(hit, true)
      hit.focus()
    } else if (e.key === "Escape") {
      const ol = lists.find((l) => l.contains(document.activeElement))
      if (ol) leaveToaster(ol)
    }
  })
  document.addEventListener("visibilitychange", () => {
    document.querySelectorAll("[data-sonner-toaster]").forEach(syncTimers)
  })
  // the sonner theme follows the page: data-theme / class / color-scheme
  // changes on <html>, or the system scheme for theme="system"
  const syncThemes = () => document.querySelectorAll("[data-sonner-toaster]").forEach(themeList)
  if (typeof MutationObserver !== "undefined") {
    new MutationObserver(syncThemes).observe(document.documentElement, {
      attributes: true,
      attributeFilter: ["data-theme", "class", "style", "dir"],
    })
  }
  if (typeof matchMedia === "function") {
    const mq = matchMedia("(prefers-color-scheme: dark)")
    if (mq.addEventListener) mq.addEventListener("change", syncThemes)
  }
}

function toasterLayer() {
  if (!sonner.layer) {
    const layer = document.createElement("div")
    layer.setAttribute("data-sonner-layer", "")
    layer.setAttribute("popover", "manual")
    layer.setAttribute("role", "region")
    layer.setAttribute("aria-live", "polite")
    layer.setAttribute("aria-relevant", "additions text")
    layer.setAttribute("aria-atomic", "false")
    // Clicking a toast never moves focus (it stays in the page or the open
    // modal, so Esc still closes the modal). Swipe uses pointer events.
    layer.addEventListener("mousedown", (e) => e.preventDefault())
    sonner.layer = layer
  }
  const opts = toasterOptions()
  sonner.layer.setAttribute("aria-label", opts.containerAriaLabel + " " + hotkeyLabel(opts.hotkey))
  hostToasts()
  return sonner.layer
}

function hotkeyLabel(keys) {
  return keys.join("+").replace(/Key/g, "").replace(/Digit/g, "")
}

// Track open modal dialogs in the order they opened (the last is on top).
function syncModals() {
  const open = [...document.querySelectorAll("dialog[open]")].filter((d) => d.matches(":modal"))
  sonner.modals = sonner.modals.filter((d) => open.includes(d))
  open.forEach((d) => { if (!sonner.modals.includes(d)) sonner.modals.push(d) })
}

// Put the layer in the topmost modal (or <body>) and keep it showing. Moving
// a popover hides it, and showing it again puts it on top of the top layer.
function hostToasts() {
  const layer = sonner.layer
  if (!layer || typeof layer.showPopover !== "function") return
  syncModals()
  const top = sonner.modals[sonner.modals.length - 1]
  const host = top
    ? [...top.querySelectorAll("[data-toast-host]")].find((h) => h.closest("dialog") === top) || top
    : document.body
  if (layer.parentNode !== host) host.appendChild(layer)
  if (!layer.matches(":popover-open")) layer.showPopover()
}

// A data attribute that may hold JSON (offsets, toast options) or plain text.
function sonnerValue(v, fallback) {
  if (v == null || v === "") return fallback
  try { return JSON.parse(v) } catch (_) { return v }
}

function toasterOptions(toasterId) {
  const section = toasterSection(toasterId)
  const d = section.dataset
  const list = (v, fallback) => (v == null ? fallback : v.split(",").map((s) => s.trim()).filter(Boolean))
  return {
    section,
    position: d.position || "bottom-right",
    expand: d.expand === "true",
    richColors: d.richColors === "true",
    closeButton: d.closeButton === "true",
    invert: d.invert === "true",
    theme: d.toastTheme || "auto", // not data-theme: the page's theme selectors match that
    dir: d.dir || "auto",
    duration: !d.duration ? TOAST_LIFETIME : /^infinity$/i.test(d.duration) ? Infinity : Number(d.duration),
    visibleToasts: d.visibleToasts ? Number(d.visibleToasts) : 3,
    gap: d.gap ? Number(d.gap) : TOAST_GAP,
    offset: sonnerValue(d.offset, null),
    mobileOffset: sonnerValue(d.mobileOffset, null),
    hotkey: list(d.hotkey, ["altKey", "KeyT"]),
    swipeDirections: list(d.swipeDirections, null),
    pauseWhenPageIsHidden: d.pauseWhenPageIsHidden !== "false",
    toastOptions: sonnerValue(d.toastOptions, {}) || {},
    containerAriaLabel: d.containerAriaLabel || "Notifications",
    closeButtonAriaLabel: d.closeButtonAriaLabel || "Close toast",
    className: d.toasterClass || "",
  }
}

// "auto" (the default) follows the page's colour scheme, which the shadcn /
// shadcn-dark themes (and brand themes) set; "system" follows the OS.
function sonnerTheme(theme) {
  if (theme === "light" || theme === "dark") return theme
  const prefersDark = typeof matchMedia === "function" && matchMedia("(prefers-color-scheme: dark)").matches
  if (theme !== "system") {
    const scheme = getComputedStyle(document.documentElement).colorScheme || ""
    const dark = /\bdark\b/.test(scheme)
    const light = /\blight\b/.test(scheme)
    if (dark !== light) return dark ? "dark" : "light"
  }
  return prefersDark ? "dark" : "light"
}

function sonnerDir(dir) {
  if (dir === "ltr" || dir === "rtl") return dir
  const attr = document.documentElement.getAttribute("dir")
  if (attr === "ltr" || attr === "rtl") return attr
  return getComputedStyle(document.documentElement).direction || "ltr"
}

function themeList(ol) {
  const opts = toasterOptions(ol.dataset.toasterId)
  ol.dataset.sonnerTheme = sonnerTheme(opts.theme)
  ol.dir = sonnerDir(opts.dir)
}

// offset / mobileOffset: a length ("24px", 24) or { top, right, bottom, left }
function sonnerOffsets(ol, opts) {
  const px = (v) => (typeof v === "number" ? v + "px" : String(v))
  ;[[opts.offset, "--offset", "24px"], [opts.mobileOffset, "--mobile-offset", "16px"]].forEach(([v, prefix, fallback]) => {
    ;["top", "right", "bottom", "left"].forEach((side) => {
      const value = v == null ? fallback : typeof v === "object" ? (v[side] == null ? fallback : px(v[side])) : px(v)
      ol.style.setProperty(prefix + "-" + side, value)
    })
  })
}

function listState(ol) {
  let s = sonnerLists.get(ol)
  if (!s) {
    s = { hover: false, interacting: false, focusWithin: false, lastFocused: null, mouse: null }
    sonnerLists.set(ol, s)
  }
  return s
}

function toasterList(toasterId, position) {
  const key = toasterId == null ? "" : String(toasterId)
  const layer = toasterLayer()
  let ol = [...layer.querySelectorAll("[data-sonner-toaster]")].find(
    (o) => (o.dataset.toasterId || "") === key && o.dataset.position === position
  )
  if (ol) return ol
  const opts = toasterOptions(toasterId)
  const [y, x] = position.split("-")
  ol = document.createElement("ol")
  ol.setAttribute("data-sonner-toaster", "")
  if (key) ol.dataset.toasterId = key
  ol.dataset.position = position
  ol.dataset.yPosition = y
  ol.dataset.xPosition = x
  ol.setAttribute("tabindex", "-1")
  if (opts.className) ol.className = opts.className
  ol.style.setProperty("--gap", opts.gap + "px")
  sonnerOffsets(ol, opts)
  themeList(ol)
  const s = listState(ol)
  const nonDismissible = (e) => e.target instanceof Element && !!e.target.closest('[data-dismissible="false"]')
  ol.addEventListener("mouseenter", (e) => { s.mouse = { x: e.clientX, y: e.clientY }; setHover(ol, true) })
  ol.addEventListener("mousemove", (e) => { s.mouse = { x: e.clientX, y: e.clientY }; setHover(ol, true) })
  ol.addEventListener("mouseleave", (e) => {
    // Firefox fires mouseleave when a toast closes under a still pointer
    const moved = !s.mouse || Math.abs(e.clientX - s.mouse.x) > 1 || Math.abs(e.clientY - s.mouse.y) > 1
    if (!s.interacting && !s.focusWithin && moved) setHover(ol, false)
  })
  ol.addEventListener("focusin", (e) => {
    if (nonDismissible(e)) return
    if (!s.focusWithin) {
      s.focusWithin = true
      s.lastFocused = e.relatedTarget && !ol.contains(e.relatedTarget) ? e.relatedTarget : null
    }
    setHover(ol, true)
  })
  ol.addEventListener("focusout", (e) => {
    if (ol.contains(e.relatedTarget)) return
    s.focusWithin = false
    s.lastFocused = null
    setHover(ol, false)
  })
  ol.addEventListener("pointerdown", (e) => {
    if (nonDismissible(e)) return
    s.interacting = true
    syncTimers(ol)
  })
  ol.addEventListener("pointerup", () => { s.interacting = false; syncTimers(ol) })
  ol.addEventListener("dragend", () => setHover(ol, false))
  layer.appendChild(ol)
  return ol
}

// Esc in the toaster: collapse it and give focus back to where it came from.
function leaveToaster(ol) {
  const s = listState(ol)
  const back = s.lastFocused
  setHover(ol, false)
  if (back && back.isConnected) back.focus({ preventScroll: true })
  else if (document.activeElement && ol.contains(document.activeElement)) document.activeElement.blur()
}

function setHover(ol, on) {
  const s = listState(ol)
  if (s.hover === on) return
  s.hover = on
  layoutToasts(ol)
  syncTimers(ol)
}

function listToasts(ol) {
  return sonner.toasts.filter((t) => t.ol === ol) // newest first
}

// The stack: every toast still in the list (removed ones too, until they
// unmount) keeps its index, so the next one steps forward once the exit
// is done; the offsets only count the toasts that stay.
function layoutToasts(ol) {
  const opts = toasterOptions(ol.dataset.toasterId)
  const hover = listState(ol).hover
  const list = listToasts(ol)
  let offset = 0
  list.forEach((t, i) => {
    const el = t.el
    el.dataset.index = String(i)
    el.dataset.front = String(i === 0)
    el.dataset.visible = String(i + 1 <= opts.visibleToasts)
    el.dataset.expanded = String(hover || (opts.expand && el.dataset.mounted === "true"))
    el.style.setProperty("--index", String(i))
    el.style.setProperty("--toasts-before", String(i))
    el.style.setProperty("--z-index", String(list.length - i))
    el.style.setProperty("--initial-height", opts.expand ? "auto" : t.height + "px")
    if (t.removed) return // keeps the offset it had (the exit starts there)
    el.style.setProperty("--offset", Math.round(offset) + "px")
    offset += t.height + opts.gap
  })
  const front = list.find((t) => !t.removed)
  ol.style.setProperty("--front-toast-height", (front ? front.height : 0) + "px")
}

// Height without the collapsed stack's scale (offsetHeight ignores
// transforms; the rect is more precise when it isn't mid-transition).
function measureToast(t) {
  const el = t.el
  const scale = el.dataset.expanded === "true" ? 1 : 1 - Number(el.dataset.index || 0) * SCALE_MULTIPLIER
  t.width = toastWidth(el) // before the auto height: read after it, the new height would animate
  el.style.setProperty("height", "auto")
  const offsetHeight = el.offsetHeight
  const rect = Math.round((el.getBoundingClientRect().height / scale + Number.EPSILON) * 100) / 100
  el.style.removeProperty("height")
  t.height = Math.abs(rect - offsetHeight) < 1 ? rect : offsetHeight
}

// Layout width, untouched by the stack's scale; NaN while it isn't rendered.
function toastWidth(el) {
  return parseFloat(getComputedStyle(el).width)
}

// A toast's height follows its width, so a new width means new heights. This
// watches the toasts rather than the viewport or the list, which catches every
// cause (rotation too) and the case the list's width misses: under the 600px
// breakpoint a 356px list holds a 324px toast, over it a 356px list holds a
// 356px one. Measured on the next frame: changing a watched toast's height
// inside the callback is a ResizeObserver loop error.
const staleToastLists = new Set()
const toastResizes = typeof ResizeObserver !== "undefined"
  ? new ResizeObserver((entries) => {
      entries.forEach(({ target }) => {
        const t = sonner.toasts.find((x) => x.el === target)
        const width = t && !t.removed ? toastWidth(target) : NaN
        if (!width || width === t.width) return
        if (!staleToastLists.size) requestAnimationFrame(measureStaleToasts)
        staleToastLists.add(t.ol)
      })
    })
  : null

function measureStaleToasts() {
  staleToastLists.forEach((ol) => {
    if (!ol.isConnected) return
    listToasts(ol).forEach((t) => { if (!t.removed) measureToast(t) })
    layoutToasts(ol)
  })
  staleToastLists.clear()
}

// Timers run unless the stack is expanded (hovered / focused), pressed, or
// the page is hidden. Loading toasts and duration: Infinity never time out.
function syncTimers(ol) {
  const s = listState(ol)
  const opts = toasterOptions(ol.dataset.toasterId)
  const paused = s.hover || s.interacting || (opts.pauseWhenPageIsHidden && document.hidden)
  listToasts(ol).forEach((t) => {
    if (paused) pauseToast(t)
    else if (!t.timer) startToastTimer(t)
  })
}
function startToastTimer(t) {
  clearTimeout(t.timer)
  t.timer = null
  if (t.removed || t.type === "loading" || t.duration === Infinity) return
  t.startedAt = Date.now()
  t.timer = setTimeout(() => {
    t.timer = null
    if (t.data.onAutoClose) t.data.onAutoClose(t)
    deleteToast(t)
  }, t.remaining)
}
function pauseToast(t) {
  if (!t.timer) return
  clearTimeout(t.timer)
  t.timer = null
  t.remaining = Math.max(0, t.remaining - (Date.now() - t.startedAt))
}

// Strings render as text; a Node (or a function returning one) as itself.
function toastContent(node, value, t) {
  if (typeof value === "function") value = value(t)
  if (value == null || value === false) return
  if (typeof Node !== "undefined" && value instanceof Node) node.appendChild(value)
  else node.textContent = String(value)
}

// An icon: markup string, a Node, or a <template data-sonner-icon="…"> in the
// toaster (an empty one hides that icon). null = no icon.
function toastIcon(section, type) {
  const tpl = section.querySelector('template[data-sonner-icon="' + type + '"]')
  if (tpl) return tpl.content.childElementCount ? tpl.content.cloneNode(true) : null
  return TOAST_ICONS[type] ? htmlNodes(TOAST_ICONS[type]) : null
}
function htmlNodes(html) {
  const tpl = document.createElement("template")
  tpl.innerHTML = html
  return tpl.content
}
function iconNodes(value) {
  if (typeof value === "function") value = value()
  if (value == null || value === false) return null
  return typeof Node !== "undefined" && value instanceof Node ? value : htmlNodes(String(value))
}

function renderToast(t) {
  const el = t.el
  const d = t.data
  const opts = toasterOptions(t.toasterId)
  const o = opts.toastOptions
  const classes = o.classes || {}
  const own = d.classes || {}
  const cls = (...names) => names.filter(Boolean).join(" ")
  const type = t.type
  const make = (tag, attrs, className) => {
    const n = document.createElement(tag)
    Object.entries(attrs || {}).forEach(([k, v]) => n.setAttribute(k, v))
    if (className) n.className = className
    return n
  }
  el.replaceChildren()
  el.className = cls(o.class, d.class, classes.toast, own.toast, classes[type], own[type])
  el.style.cssText = [o.style, d.style].filter(Boolean).join(";")
  el.setAttribute("role", type === "error" ? "alert" : "status")
  el.setAttribute("aria-live", type === "error" || d.important ? "assertive" : "polite")
  el.dataset.type = type
  el.dataset.styled = String(!(d.component || d.unstyled || o.unstyled))
  el.dataset.richColors = String(d.richColors != null ? !!d.richColors : opts.richColors)
  el.dataset.invert = String(!!(d.invert || opts.invert))
  el.dataset.promise = String(!!d.promise)
  el.dataset.dismissible = String(t.dismissible)
  if (d.testId) el.dataset.testid = d.testId

  const closeButton = d.closeButton != null ? d.closeButton : o.closeButton != null ? o.closeButton : opts.closeButton
  const closeIcon = toastIcon(opts.section, "close")
  if (closeButton && !d.component && type !== "loading" && closeIcon) {
    const close = make("button", { type: "button", "data-close-button": "", "data-disabled": "false", "aria-label": o.closeButtonAriaLabel || opts.closeButtonAriaLabel }, cls(classes.closeButton, own.closeButton))
    close.appendChild(closeIcon)
    close.addEventListener("click", () => {
      if (!t.dismissible) return
      deleteToast(t)
      if (d.onDismiss) d.onDismiss(t)
    })
    el.appendChild(close)
  }

  if (d.component) {
    toastContent(el, typeof d.component === "function" ? d.component(t.id) : d.component, t)
    t.settling = false
    return
  }

  const typeIcon = d.icon !== undefined ? iconNodes(d.icon) : toastIcon(opts.section, type)
  if (d.icon !== null && typeIcon) {
    const icon = make("div", { "data-icon": "" }, cls(classes.icon, own.icon))
    const loader = (visible) => {
      const wrap = make("div", { "data-visible": String(visible) }, cls("sonner-loader", classes.loader, own.loader))
      const spinner = toastIcon(opts.section, "loading")
      if (spinner) wrap.appendChild(spinner)
      return wrap
    }
    if (type === "loading") icon.appendChild(d.icon ? typeIcon : loader(true))
    else {
      // a settled promise keeps its spinner one more render, fading out
      if (d.promise && t.settling) icon.appendChild(loader(false))
      icon.appendChild(typeIcon)
    }
    el.appendChild(icon)
  }
  t.settling = false

  const content = make("div", { "data-content": "" }, cls(classes.content, own.content))
  const title = make("div", { "data-title": "" }, cls(classes.title, own.title))
  toastContent(title, t.title, t)
  content.appendChild(title)
  if (d.description != null && d.description !== "") {
    const desc = make("div", { "data-description": "" }, cls(o.descriptionClass, d.descriptionClass, classes.description, own.description))
    toastContent(desc, d.description, t)
    content.appendChild(desc)
  }
  el.appendChild(content)

  const button = (spec, cancel) => {
    if (typeof Node !== "undefined" && spec instanceof Node) return spec
    const b = make("button", { type: "button", "data-button": "" }, cancel ? cls(classes.cancelButton, own.cancelButton) : cls(classes.actionButton, own.actionButton))
    if (cancel) b.setAttribute("data-cancel", "")
    const style = cancel ? (d.cancelButtonStyle != null ? d.cancelButtonStyle : o.cancelButtonStyle) : (d.actionButtonStyle != null ? d.actionButtonStyle : o.actionButtonStyle)
    if (style) b.style.cssText = style
    toastContent(b, spec.label, t)
    b.addEventListener("click", (e) => {
      if (cancel) {
        if (!t.dismissible) return
        if (spec.onClick) spec.onClick(e)
        if (spec.reload && !e.defaultPrevented) return window.location.reload()
        deleteToast(t)
      } else {
        if (spec.onClick) spec.onClick(e)
        // reload: true loads the page again in full, here in the browser (no
        // round trip, so it works while the socket is down); the toast stays
        // until the page goes
        if (spec.reload && !e.defaultPrevented) return window.location.reload()
        if (!e.defaultPrevented) deleteToast(t)
      }
    })
    return b
  }
  if (d.cancel) el.appendChild(button(d.cancel, true))
  if (d.action) el.appendChild(button(d.action, false))
}

// Swipe toward the edges the stack sits on (bottom-right: down or right);
// the other way is dampened, not blocked. 45px or a quick flick dismisses.
function bindSwipe(t) {
  const el = t.el
  let start = null
  let startedAt = 0
  let axis = null
  const amount = (k) => parseFloat(el.style.getPropertyValue("--swipe-amount-" + k)) || 0
  const directions = () => toasterOptions(t.toasterId).swipeDirections || t.position.split("-")
  const damp = (delta) => {
    const v = delta * (1 / (1.5 + Math.abs(delta) / 20))
    return Math.abs(v) < Math.abs(delta) ? v : delta
  }
  const reset = () => {
    start = null
    axis = null
    el.style.setProperty("--swipe-amount-x", "0px")
    el.style.setProperty("--swipe-amount-y", "0px")
    el.dataset.swiped = "false"
    el.dataset.swiping = "false"
  }
  el.addEventListener("pointerdown", (e) => {
    if (t.type === "loading" || t.removed || e.button !== 0) return
    startedAt = Date.now()
    if (e.target instanceof Element && e.target.closest("button, a")) return
    try { el.setPointerCapture(e.pointerId) } catch (_) { /* pointer already gone */ }
    el.dataset.swiping = "true"
    start = { x: e.clientX, y: e.clientY }
  })
  el.addEventListener("pointermove", (e) => {
    if (!start || !t.dismissible) return
    if (window.getSelection && window.getSelection().toString().length > 0) return
    const dx = e.clientX - start.x
    const dy = e.clientY - start.y
    if (!axis && (Math.abs(dx) > 1 || Math.abs(dy) > 1)) axis = Math.abs(dx) > Math.abs(dy) ? "x" : "y"
    const dirs = directions()
    let x = 0
    let y = 0
    if (axis === "y" && (dirs.includes("top") || dirs.includes("bottom"))) {
      y = (dirs.includes("top") && dy < 0) || (dirs.includes("bottom") && dy > 0) ? dy : damp(dy)
    } else if (axis === "x" && (dirs.includes("left") || dirs.includes("right"))) {
      x = (dirs.includes("left") && dx < 0) || (dirs.includes("right") && dx > 0) ? dx : damp(dx)
    }
    if (x || y) el.dataset.swiped = "true"
    el.style.setProperty("--swipe-amount-x", x + "px")
    el.style.setProperty("--swipe-amount-y", y + "px")
  })
  const end = () => {
    if (!start || el.dataset.swipeOut === "true") return
    const x = amount("x")
    const y = amount("y")
    const swipe = axis === "x" ? x : y
    const velocity = Math.abs(swipe) / Math.max(1, Date.now() - startedAt)
    const dirs = directions()
    const allowed = axis === "x" ? dirs.includes(x > 0 ? "right" : "left") : axis === "y" ? dirs.includes(y > 0 ? "bottom" : "top") : false
    if (t.dismissible && allowed && (Math.abs(swipe) >= SWIPE_THRESHOLD || velocity > 0.11)) {
      start = null
      if (t.data.onDismiss) t.data.onDismiss(t)
      el.dataset.swipeDirection = axis === "x" ? (x > 0 ? "right" : "left") : y > 0 ? "down" : "up"
      deleteToast(t)
      el.dataset.swipeOut = "true"
      return
    }
    reset()
  }
  el.addEventListener("pointerup", end)
  el.addEventListener("pointercancel", end)
  el.addEventListener("dragend", reset)
}

const TOAST_TYPES = ["default", "success", "info", "warning", "error", "loading"]

function createToast(message, data) {
  data = Object.assign({}, data)
  const id = data.id != null && data.id !== "" ? data.id : ++sonner.seq
  delete data.id
  const type = TOAST_TYPES.includes(data.type) ? data.type : "default"
  delete data.type
  const dismissible = data.dismissible != null ? data.dismissible !== false : data.dismissable !== false
  const existing = sonner.toasts.find((t) => t.id === id)
  if (existing && !existing.removed) {
    // An update: merged into the toast, its timer starts over.
    const wasLoading = existing.type === "loading"
    delete data.position
    delete data.toasterId
    existing.data = Object.assign(existing.data, data)
    existing.title = message
    existing.type = type
    existing.dismissible = dismissible
    existing.duration = toastDuration(existing)
    existing.remaining = existing.duration
    existing.settling = wasLoading && type !== "loading"
    renderToast(existing)
    layoutToasts(existing.ol)
    measureToast(existing)
    layoutToasts(existing.ol)
    startToastTimer(existing)
    syncTimers(existing.ol)
    return id
  }
  if (existing) unmountToast(existing) // dismissed but still leaving: a new toast

  const toasterId = data.toasterId != null && data.toasterId !== "" ? String(data.toasterId) : undefined
  const position = data.position || toasterOptions(toasterId).position
  const ol = toasterList(toasterId, position)
  const t = { id, toasterId, position, ol, title: message, type, dismissible, data, removed: false, timer: null }
  t.duration = toastDuration(t)
  t.remaining = t.duration
  const el = document.createElement("li")
  el.setAttribute("data-sonner-toast", "")
  el.setAttribute("aria-atomic", "true")
  el.setAttribute("tabindex", "0")
  el.dataset.mounted = "false"
  el.dataset.removed = "false"
  el.dataset.swiping = "false"
  el.dataset.swiped = "false"
  el.dataset.swipeOut = "false"
  el.dataset.yPosition = position.split("-")[0]
  el.dataset.xPosition = position.split("-")[1]
  t.el = el
  renderToast(t)
  sonner.toasts.unshift(t)
  ol.prepend(el) // newest first, in reading and tab order too
  measureToast(t)
  layoutToasts(ol)
  if (toastResizes) toastResizes.observe(el)
  bindSwipe(t)
  // next frame: flip data-mounted so the enter transition runs
  requestAnimationFrame(() => requestAnimationFrame(() => {
    el.dataset.mounted = "true"
    if (toasterOptions(toasterId).expand) layoutToasts(ol)
  }))
  syncTimers(ol)
  return id
}

function toastDuration(t) {
  const opts = toasterOptions(t.toasterId)
  const d = t.data.duration != null ? t.data.duration : opts.toastOptions.duration != null ? opts.toastOptions.duration : opts.duration
  return /^infinity$/i.test(String(d)) ? Infinity : Number(d)
}

// Starts the exit: sonner's data-removed transition, unmounted 200ms later.
function deleteToast(t) {
  if (t.removed) return
  t.removed = true
  clearTimeout(t.timer)
  t.timer = null
  t.el.dataset.removed = "true"
  layoutToasts(t.ol)
  t.unmount = setTimeout(() => unmountToast(t), TOAST_UNMOUNT_MS)
}

function unmountToast(t) {
  clearTimeout(t.unmount)
  if (!sonner.toasts.includes(t)) return
  const ol = t.ol
  const s = listState(ol)
  const hadFocus = t.el.contains(document.activeElement)
  if (toastResizes) toastResizes.unobserve(t.el)
  t.el.remove()
  sonner.toasts = sonner.toasts.filter((x) => x !== t)
  const left = listToasts(ol)
  if (left.length <= 1) s.hover = false
  if (!left.length) {
    const back = s.lastFocused
    s.focusWithin = false
    s.lastFocused = null
    ol.remove()
    if (hadFocus && back && back.isConnected) back.focus({ preventScroll: true })
    return
  }
  layoutToasts(ol)
  syncTimers(ol)
  if (hadFocus) ol.focus({ preventScroll: true })
}

// `how`: "auto" (timer ran out -> onAutoClose), "silent" (no callback), or
// omitted (toast.dismiss() -> onDismiss), as in sonner.
function dismissToast(id, how) {
  const targets = sonner.toasts.filter((t) => !t.removed && (id == null || t.id === id))
  targets.forEach((t) => {
    const cb = how === "auto" ? t.data.onAutoClose : how === "silent" ? null : t.data.onDismiss
    deleteToast(t)
    if (cb) cb(t)
  })
  return id
}

function toast(message, data) { return createToast(message, data) }
;["success", "info", "warning", "error", "loading"].forEach((type) => {
  toast[type] = (message, data) => createToast(message, Object.assign({}, data, { type }))
})
toast.message = (message, data) => createToast(message, Object.assign({}, data, { type: "default" }))
toast.dismiss = (id) => dismissToast(id)
// Headless: `render(id)` returns your markup (a Node or an HTML-free string);
// it gets the stack, timers and swipe but none of the toast chrome.
toast.custom = (render, data) => createToast("", Object.assign({}, data, { component: render, type: "default" }))
toast.getActiveToasts = () =>
  sonner.toasts
    .filter((t) => !t.removed)
    .map((t) => Object.assign({}, t.data, { id: t.id, type: t.type, title: t.title, position: t.position, toasterId: t.toasterId }))

// loading / success / error: a string, or a function of the result (or the
// error) returning a string, or { message, ...toast options }. A fetch
// Response that isn't ok counts as an error.
toast.promise = (promise, data) => {
  if (!data) return
  const { loading, success, error, finally: onFinally, description, ...rest } = data
  const resolve = (v, arg) => {
    const out = typeof v === "function" ? v(arg) : v
    return out && typeof out === "object" && !(typeof Node !== "undefined" && out instanceof Node) && "message" in out
      ? out
      : { message: out }
  }
  const settle = (type, spec, arg) => {
    const { message, ...more } = resolve(spec, arg)
    const extra = { id, type }
    if (type === "success" && typeof description === "function") extra.description = description(arg)
    return createToast(message, Object.assign({}, rest, { promise: true }, more, extra))
  }
  let id
  if (loading !== undefined) {
    const { message, ...more } = resolve(loading)
    id = createToast(message, Object.assign({}, rest, { promise: true, type: "loading", description: typeof description === "function" ? undefined : description }, more))
  }
  let shouldDismiss = id !== undefined
  Promise.resolve(typeof promise === "function" ? promise() : promise)
    .then((response) => {
      if (response && typeof response === "object" && typeof response.ok === "boolean" && !response.ok) {
        shouldDismiss = false
        const fallback = "status" in response ? "HTTP error! Status: " + response.status : "Error! " + response
        id = settle("error", error !== undefined ? error : fallback, response)
      } else if (success !== undefined) {
        shouldDismiss = false
        id = settle("success", success, response)
      }
    })
    .catch((err) => {
      if (error !== undefined) {
        shouldDismiss = false
        id = settle("error", error, err)
      }
    })
    .finally(() => {
      if (shouldDismiss) dismissToast(id)
      if (onFinally) onFinally()
    })
  return id
}

// LiveView: ShadcnDaisyui.Components.push_toast/3 pushes "shadcn:toast",
// which LiveView dispatches on window as "phx:shadcn:toast"; one window
// listener renders it. (The <.toaster> sits in the root layout, outside every
// LiveView, where LiveView may never mount its hook and a hook's pushEvent has
// no view to reach.) An action with an `event` is pushed to the main view;
// one with `reload` reloads the page (no round trip: the socket may be down).
function pushToastEvent(event, value) {
  const main = document.querySelector("[data-phx-main]") || document.querySelector("[data-phx-session]")
  const socket = sonner.liveSocket || window.liveSocket
  if (main && socket) socket.execJS(main, JSON.stringify([["push", { event, value }]]))
}

if (typeof window !== "undefined" && !window.__shadcnServerToasts) {
  window.__shadcnServerToasts = true
  window.addEventListener("phx:shadcn:toast", (e) => toastFromServer(e.detail))
}

const SERVER_TOAST_KEYS = {
  id: "id", description: "description", position: "position", important: "important",
  close_button: "closeButton", rich_colors: "richColors", invert: "invert",
  dismissible: "dismissible", class: "class", description_class: "descriptionClass",
  unstyled: "unstyled", toaster_id: "toasterId", test_id: "testId", duration: "duration",
}

function toastFromServer(payload) {
  const p = payload || {}
  if (p.dismiss) return dismissToast(p.id != null ? p.id : undefined)
  const wrap = (spec) =>
    spec && {
      label: spec.label,
      reload: spec.reload === true,
      onClick: () => { if (spec.event) pushToastEvent(spec.event, spec.value || {}) },
    }
  const opts = { type: p.type, action: wrap(p.action), cancel: wrap(p.cancel) }
  Object.entries(SERVER_TOAST_KEYS).forEach(([from, to]) => { if (p[from] != null) opts[to] = p[from] })
  if (p.classes) opts.classes = p.classes
  // icon: a heroicon class ("hero-sparkles"), or false for none
  if (p.icon === false) opts.icon = null
  else if (typeof p.icon === "string") {
    const span = document.createElement("span")
    span.className = p.icon
    span.setAttribute("data-sonner-heroicon", "")
    span.setAttribute("aria-hidden", "true")
    opts.icon = span
  }
  return createToast(p.message, opts)
}

// ---- Flash as Sonner ---------------------------------------------------------
// <.flash> (ShadcnDaisyui.CoreComponents) renders a [data-flash] element that
// stays the source of truth: LiveView owns it, so it can't move into an open
// modal. While this module is loaded it is hidden (html[data-sonner-flash])
// and shown as a toast instead - in the toast layer, so it sits above sheets
// and dialogs and stays clickable. Info flashes clear after their duration
// (paused on hover/focus) and have no close button unless the toaster gives
// every toast one; errors stay and always have one. Closing or timing out
// clicks the flash's own close button, whose phx-click pushes lv:clear-flash.
const flashes = new Map() // el -> { key, observer }

function flashVisible(el) {
  return el.isConnected && !el.hidden && el.style.display !== "none"
}

function syncFlash(el) {
  let f = flashes.get(el)
  if (!f) {
    f = { key: null }
    f.observer = new MutationObserver(() => syncFlash(el))
    f.observer.observe(el, { attributes: true, attributeFilter: ["hidden", "style"], childList: true, subtree: true, characterData: true })
    flashes.set(el, f)
  }
  const id = "flash:" + el.id
  if (!flashVisible(el)) {
    if (!el.isConnected) { f.observer.disconnect(); flashes.delete(el) }
    if (f.key != null) dismissToast(id, "silent")
    f.key = null
    return
  }
  const text = (sel) => { const n = el.querySelector(sel); return n ? n.textContent.trim() : "" }
  const title = text("[data-flash-title]")
  const message = text("[data-flash-message]")
  const type = el.dataset.type === "error" ? "error" : "success"
  const key = [type, title, message].join("\u0000")
  if (key === f.key) return
  f.key = key
  const close = () => { const b = el.querySelector("[data-flash-close]"); if (b) b.click() }
  createToast(title || message, {
    id,
    type,
    description: title ? message : undefined,
    duration: type === "error" ? Infinity : Number(el.dataset.duration) || 5000,
    position: el.dataset.position,
    closeButton: type === "error" ? true : undefined,
    onDismiss: close,
    onAutoClose: close,
  })
}

function syncFlashes() {
  flashes.forEach((_f, el) => { if (!el.isConnected) syncFlash(el) })
  document.querySelectorAll("[data-flash][id]").forEach(syncFlash)
}

// One observer keeps both in step with the page: a dialog opening or closing
// (the `open` attribute flips before the next paint, whoever called
// showModal) re-hosts the toast layer; LiveView patches add/remove flashes
// or drop a layer that sat in a dialog without a toast host.
if (typeof window !== "undefined" && typeof MutationObserver !== "undefined" && !window.__shadcnToastLayer) {
  window.__shadcnToastLayer = true
  const start = () => {
    document.documentElement.setAttribute("data-sonner-flash", "")
    syncFlashes()
    new MutationObserver((records) => {
      let dialogs = false
      let nodes = false
      for (const r of records) {
        if (r.type === "attributes") dialogs = true
        else nodes = true
      }
      if (sonner.layer && (dialogs || !sonner.layer.isConnected || !sonner.layer.matches(":popover-open"))) hostToasts()
      if (nodes) syncFlashes()
    }).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["open"] })
    // dialog toggle/close don't bubble; listen in the capture phase
    document.addEventListener("toggle", (e) => { if (e.target instanceof HTMLDialogElement) hostToasts() }, true)
    document.addEventListener("close", (e) => { if (e.target instanceof HTMLDialogElement) hostToasts() }, true)
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start)
  else start()
}

// Deprecated (0.4): the docs-demo toast. Use toast() instead.
function showToast(variant) {
  const success = variant === "success"
  return toast(success ? "Changes saved" : "Event has been created", {
    type: success ? "success" : "default",
    description: "Sunday, December 03 at 9:00 AM",
    action: { label: "Undo" },
  })
}

function initResizable(root) {
    if (root.dataset.rsInit) return
    root.dataset.rsInit = "1"
    const left = root.querySelector(".resizable-panel")
    const handle = root.querySelector(".resizable-handle")
    if (!left || !handle) return
    let dragging = false
    const move = (e) => {
      if (!dragging) return
      const rect = root.getBoundingClientRect()
      const clientX = e.clientX != null ? e.clientX : (e.touches && e.touches[0].clientX)
      const pct = Math.min(100, Math.max(0, ((clientX - rect.left) / rect.width) * 100))
      left.style.flex = "0 0 auto"
      left.style.width = pct + "%"
    }
    handle.addEventListener("pointerdown", (e) => {
      dragging = true
      handle.setPointerCapture(e.pointerId)
      document.body.style.userSelect = "none"
    })
    handle.addEventListener("pointermove", move)
    handle.addEventListener("pointerup", (e) => {
      dragging = false
      try { handle.releasePointerCapture(e.pointerId) } catch (_) {}
      document.body.style.userSelect = ""
    })
}

// Dead views: a tapped dock button becomes the active one. A button that opens
// a popup (aria-haspopup, e.g. the app shell's Menu) is not a destination.
function initDock(scope) {
  ;(scope || document).addEventListener("click", (e) => {
    const btn = e.target.closest(".dock button:not([aria-haspopup])")
    if (!btn) return
    btn.parentElement.querySelectorAll("button").forEach((b) => b.classList.remove("dock-active"))
    btn.classList.add("dock-active")
  })
}

  // Server/echo reconciliation for hook-driven form controls. A LiveView patch
  // re-renders the server's opinion of the value; `changed()` tells a genuine
  // server change (a reset, a cap) apart from the echo of a value we emitted
  // ourselves, so fast toggling never snaps back to a stale echo.
  function serverValue(read) {
    let last = read()
    const sent = []
    return {
      initial: last,
      sent(key) { sent.push(key); if (sent.length > 50) sent.shift() },
      changed() {
        const now = read()
        if (now === last) return null
        last = now
        const i = sent.indexOf(now)
        if (i >= 0) { sent.splice(0, i + 1); return null }
        sent.length = 0
        return now
      },
    }
  }

  const emitChange = (input) =>
    ["input", "change"].forEach((t) => input.dispatchEvent(new Event(t, { bubbles: true })))

  // Select + Combobox, single or multiple (`data-multiple` on the root). `p` is
  // the data-attribute prefix: "select" | "combobox". All state lives here and
  // sync() writes it to the DOM, so the hook's updated() can restore an open
  // list, the label, the checks and the hidden inputs after a LiveView patch
  // re-renders the server markup. Every listener is delegated on the root, so
  // options the server adds or replaces keep working.
  //
  // Creatable combobox (`data-create`): a last `[data-combobox-create]` row
  // offers the search text when no option label (or value) equals it, case and
  // surrounding spaces ignored. Values added that way get a row of their own
  // (`data-created`), re-inserted after each patch until the server renders a
  // real option for them. `hook` (LiveView) pushes `data-on-create`.
  //
  // Action rows (`<:action>`, `[data-<p>-action]`): buttons pinned below the
  // list, outside the listbox (a screen reader hears a button). The arrow keys
  // reach them after the last option, whatever the search; choosing one
  // closes the list, focuses the trigger and lets the click run on (its
  // phx-click / invoker command). Enter clicks it. The value never changes.
  function initPicker(root, p, hook) {
    // a page that runs initShadcnDaisyui() before LiveView mounts the hook
    // already has a picker here: hand it the hook so on_create still pushes
    if (root.__sdPicker) { if (hook) root.__sdPicker.hook = hook; return root.__sdPicker }
    const q = (part) => root.querySelector("[data-" + p + "-" + part + "]")
    if (!q("trigger") || !q("panel")) return null
    const multiple = root.hasAttribute("data-multiple")
    const itemSel = p === "select" ? "[data-select-item]" : ".combo-item[data-value]"
    if (!root.id) root.id = "sd-" + p + "-" + (++a11yUid)
    const listId = root.id + "-list"
    const items = () => [...root.querySelectorAll(itemSel)]
    const text = (it) => ((it.querySelector("[data-label]") || it).textContent || "").trim()
    const label0 = q("label")
    const placeholder = root.dataset.placeholder ?? (label0 ? label0.textContent.trim() : "")
    const row = (it) => (it.parentElement && it.parentElement.tagName === "LI" ? it.parentElement : it)
    const createOn = p === "combobox" && root.hasAttribute("data-create")
    const createMax = parseInt(root.dataset.createMax, 10) || 80
    const createLabel = root.dataset.createLabel || 'Add "%{value}"'
    const CREATE = "\u0000create" // activeValue of the Add row
    const createRow = () => (createOn ? root.querySelector("[data-combobox-create]") : null)
    const actionSel = "[data-" + p + "-action]"
    const ACTION = "\u0000action:" // activeValue of an action row, + its index
    const actions = () => [...root.querySelectorAll(actionSel)]
    const rowSel = itemSel + (createOn ? ", [data-combobox-create]" : "") + ", " + actionSel
    const key = (it) =>
      it.hasAttribute("data-combobox-create") ? CREATE
        : it.matches(actionSel) ? ACTION + actions().indexOf(it)
        : it.dataset.value
    let created = []

    // the server's value: options it marked data-selected, else the hidden inputs
    const readServer = () => {
      let v = items().filter((it) => it.hasAttribute("data-selected")).map((it) => it.dataset.value)
      if (!v.length) {
        v = [...root.querySelectorAll("[data-" + p + "-input], [data-" + p + "-value]")].map((i) => i.value).filter(Boolean)
      }
      return JSON.stringify(multiple ? [...new Set(v)].sort() : v.slice(0, 1))
    }
    const server = serverValue(readServer)
    // a row for each added value the server markup doesn't carry yet
    const ensureCreated = () => {
      const list = q("list")
      if (!list || !created.length) return
      // the server's option for it may use another value (an id): match labels too
      const have = new Set(items().flatMap((it) => [it.dataset.value, text(it).toLowerCase()]))
      const cr = createRow()
      created.filter((v) => !have.has(v) && !have.has(v.toLowerCase())).forEach((v) => {
        const b = document.createElement("button")
        b.type = "button"; b.className = "combo-item"; b.dataset.value = v
        b.setAttribute("data-created", "")
        const mark = document.createElement("span")
        mark.setAttribute("aria-hidden", "true")
        if (multiple) {
          mark.className = "facet-check"
          const c = document.createElement("span"); c.className = "hero-check size-3.5"
          mark.appendChild(c)
        } else mark.className = "hero-check size-4 shrink-0"
        const lab = document.createElement("span")
        lab.setAttribute("data-label", ""); lab.className = "truncate"; lab.textContent = v
        b.append(mark, lab)
        const li = document.createElement("li")
        li.appendChild(b)
        list.insertBefore(li, cr ? row(cr) : null)
      })
    }
    const ordered = (vals) => {
      const order = items().map((it) => it.dataset.value)
      const rank = (v) => { const i = order.indexOf(v); return i < 0 ? order.length : i }
      return [...new Set(vals)].sort((a, b) => rank(a) - rank(b))
    }
    let selected = ordered(JSON.parse(server.initial))
    let isOpen = false, query = "", activeValue = null
    // the list floats in the top layer (a dialog or a scrolling card doesn't
    // clip it), as wide as the trigger; it closes once the trigger is gone
    const float = floatPanel(root, () => q("panel"), () => q("trigger"), {
      width: true,
      onLost: (back) => { open(false); if (back) q("trigger").focus({ preventScroll: true }) },
    })

    const matches = (it) => !query || (text(it) + " " + it.dataset.value).toLowerCase().includes(query.toLowerCase())
    // the text the Add row offers, or "" (off, blank, too long, or an exact match)
    const createText = () => {
      if (!createOn) return ""
      const t = query.trim()
      if (!t || t.length > createMax) return ""
      const n = t.toLowerCase()
      const exact = items().some((it) => text(it).toLowerCase() === n || (it.dataset.value || "").trim().toLowerCase() === n)
      return exact ? "" : t
    }
    const visible = () => {
      const vis = items().filter(matches)
      const cr = createRow()
      if (cr && createText()) vis.push(cr)
      return vis.concat(actions().filter((a) => !a.disabled))
    }
    const activeEl = () => visible().find((it) => key(it) === activeValue)

    const renderLabel = () => {
      const lab = q("label")
      if (!lab) return
      const chosen = items().filter((it) => selected.includes(it.dataset.value))
      lab.classList.toggle("text-muted-foreground", chosen.length === 0)
      const t = document.createElement("span")
      t.className = "truncate"
      t.textContent = chosen.length ? chosen.slice(0, multiple ? 2 : 1).map(text).join(", ") : placeholder
      lab.replaceChildren(t)
      if (multiple && chosen.length > 2) {
        const more = document.createElement("span")
        more.className = "shrink-0 text-muted-foreground"
        more.textContent = "+" + (chosen.length - 2)
        const sr = document.createElement("span")
        sr.className = "sr-only"; sr.textContent = " more"
        more.appendChild(sr)
        lab.appendChild(more)
      }
    }

    const writeInputs = () => {
      const single = q("input")
      if (single) single.value = selected[0] || ""
      const sentinel = q("sentinel")
      if (!sentinel) return
      const cur = [...root.querySelectorAll("input[data-" + p + "-value]")]
      if (cur.map((i) => i.value).join("\u0000") === selected.join("\u0000")) return
      cur.forEach((i) => i.remove())
      let after = sentinel
      selected.forEach((v) => {
        const i = document.createElement("input")
        i.type = "hidden"; i.name = sentinel.name + "[]"; i.value = v; i.disabled = sentinel.disabled
        i.setAttribute("data-" + p + "-value", "")
        after.after(i); after = i
      })
    }

    const sync = () => {
      ensureCreated()
      const trigger = q("trigger"), panel = q("panel"), list = q("list") || panel, search = q("search")
      list.id = listId
      list.setAttribute("role", "listbox")
      if (multiple) list.setAttribute("aria-multiselectable", "true")
      panel.classList.toggle("hidden", !isOpen)
      if (p === "select") trigger.setAttribute("role", "combobox")
      trigger.setAttribute("aria-haspopup", "listbox")
      trigger.setAttribute("aria-expanded", String(isOpen))
      if (search) {
        search.setAttribute("role", "combobox")
        search.setAttribute("aria-expanded", String(isOpen))
        search.setAttribute("aria-autocomplete", "list")
        if (!search.getAttribute("aria-label")) search.setAttribute("aria-label", "Search options")
        if (search.value !== query) search.value = query
      }
      let shown = 0
      items().forEach((it, i) => {
        const on = selected.includes(it.dataset.value)
        it.id = listId + "-opt-" + i
        it.setAttribute("role", "option")
        it.setAttribute("aria-selected", String(on))
        it.tabIndex = -1
        const chk = it.querySelector(":scope > .hero-check")
        if (chk) chk.classList.toggle("opacity-0", !on)
        const m = matches(it)
        row(it).classList.toggle("hidden", !m)
        if (m) shown++
      })
      const cr = createRow(), ct = createText()
      if (cr) {
        cr.id = listId + "-create"
        cr.setAttribute("role", "option")
        cr.setAttribute("aria-selected", "false")
        cr.tabIndex = -1
        row(cr).classList.toggle("hidden", !ct)
        const label = createLabel.split("%{value}").join(ct)
        const span = cr.querySelector("[data-create-text]") || cr
        if (ct && span.textContent !== label) span.textContent = label
      }
      const empty = q("empty")
      if (empty) empty.classList.toggle("hidden", shown > 0 || !!(cr && ct))
      const clear = q("clear")
      if (clear) clear.classList.toggle("hidden", selected.length === 0)
      let act = isOpen ? activeEl() : null
      if (isOpen && !act) { act = visible()[0] || null; activeValue = act ? key(act) : null }
      items().forEach((it) => it.classList.toggle("is-active", it === act))
      if (cr) cr.classList.toggle("is-active", cr === act)
      const acts = actions()
      acts.forEach((a, i) => {
        if (!a.id) a.id = listId + "-action-" + i
        a.tabIndex = -1
        a.classList.toggle("is-active", a === act)
      })
      const box = q("actions")
      const controls = box ? listId + " " + (box.id || (box.id = root.id + "-actions")) : listId
      trigger.setAttribute("aria-controls", controls)
      if (search) search.setAttribute("aria-controls", controls)
      const owner = search || trigger
      if (act) owner.setAttribute("aria-activedescendant", act.id)
      else owner.removeAttribute("aria-activedescendant")
      renderLabel()
      writeInputs()
      float.sync(isOpen)
    }

    const emit = () => {
      server.sent(JSON.stringify([...selected].sort()))
      const target = q("sentinel") || q("input")
      if (target) emitChange(target)
      root.dispatchEvent(new CustomEvent(p + "-change", {
        bubbles: true,
        detail: { value: multiple ? [...selected] : selected[0] || null },
      }))
    }

    const open = (o) => {
      if (o === isOpen) return
      isOpen = o
      if (o) {
        query = ""
        const first = items().find((it) => selected.includes(it.dataset.value))
        activeValue = first ? first.dataset.value : null
      }
      sync()
      if (o) {
        const search = q("search")
        if (search) search.focus()
        const a = activeEl(); if (a) a.scrollIntoView({ block: "nearest" })
      }
    }

    // choose the Add row: select the trimmed search text like any value
    const create = () => {
      const v = createText()
      if (!v) return
      if (!created.includes(v)) created.push(v)
      ensureCreated()
      const onCreate = root.dataset.onCreate
      if (onCreate && api.hook) api.hook.pushEvent(onCreate, { id: root.id, value: v })
      root.dispatchEvent(new CustomEvent(p + "-create", { bubbles: true, detail: { value: v } }))
      activeValue = v
      if (multiple) {
        query = ""
        const added = !selected.includes(v)
        selected = ordered([...selected, v])
        sync(); if (added) emit()
        const search = q("search"); if (search) search.focus()
      } else {
        const changed = selected[0] !== v
        selected = [v]
        isOpen = false
        sync(); if (changed) emit()
        q("trigger").focus()
      }
    }

    // an action row was clicked: close, hand focus back, let the click run on
    const runAction = () => {
      open(false)
      q("trigger").focus({ preventScroll: true })
    }

    const toggle = (it) => {
      if (key(it) === CREATE) { create(); return }
      // Enter on an action row: a real click, so its phx-click / command runs
      if (it.matches(actionSel)) { it.click(); return }
      const v = it.dataset.value
      activeValue = v
      if (multiple) {
        selected = ordered(selected.includes(v) ? selected.filter((x) => x !== v) : [...selected, v])
        sync(); emit()
      } else {
        const changed = selected[0] !== v
        selected = [v]
        isOpen = false
        sync(); if (changed) emit()
        q("trigger").focus()
      }
    }

    const clear = () => {
      if (!selected.length) return
      selected = []
      sync(); emit()
      ;(q("search") || q("trigger")).focus()
    }

    const move = (to) => {
      const vis = visible()
      if (!vis.length) return
      const i = vis.findIndex((it) => key(it) === activeValue)
      const n = to === "first" ? 0 : to === "last" ? vis.length - 1 : i < 0 ? 0 : (i + to + vis.length) % vis.length
      activeValue = key(vis[n])
      sync()
      vis[n].scrollIntoView({ block: "nearest" })
    }

    root.addEventListener("keydown", (e) => {
      const fromSearch = e.target.matches("[data-" + p + "-search]")
      if (!fromSearch && !e.target.matches("[data-" + p + "-trigger]")) return
      if (!isOpen) {
        if (!fromSearch && ["ArrowDown", "ArrowUp", "Enter", " "].includes(e.key)) { e.preventDefault(); open(true) }
        return
      }
      switch (e.key) {
        case "ArrowDown": e.preventDefault(); move(1); break
        case "ArrowUp": e.preventDefault(); move(-1); break
        case "Home": if (!fromSearch) { e.preventDefault(); move("first") } break
        case "End": if (!fromSearch) { e.preventDefault(); move("last") } break
        case "Enter": e.preventDefault(); if (activeEl()) toggle(activeEl()); break
        case " ": if (!fromSearch) { e.preventDefault(); if (activeEl()) toggle(activeEl()) } break
        // preventDefault also stops Esc from closing a surrounding <dialog> (sheet)
        case "Escape": e.preventDefault(); e.stopPropagation(); open(false); q("trigger").focus(); break
        case "Tab": if (!multiple) open(false); break
      }
    })
    // keep focus on the trigger / search box while clicking rows
    root.addEventListener("mousedown", (e) => {
      if (e.target.closest(rowSel + ", [data-" + p + "-clear-btn]")) e.preventDefault()
    })
    root.addEventListener("click", (e) => {
      if (e.target.closest("[data-" + p + "-trigger]")) { open(!isOpen); return }
      const a = e.target.closest(actionSel)
      if (a) { if (!a.disabled) runAction(); return }
      const it = e.target.closest(rowSel)
      if (it) { toggle(it); return }
      if (e.target.closest("[data-" + p + "-clear-btn]")) clear()
    })
    root.addEventListener("mouseover", (e) => {
      const it = e.target.closest(rowSel)
      if (it && !it.disabled && isOpen && key(it) !== activeValue) { activeValue = key(it); sync() }
    })
    // the search box is not a form field: keep its keystrokes away from phx-change
    root.addEventListener("input", (e) => {
      if (!e.target.matches("[data-" + p + "-search]")) return
      e.stopPropagation()
      query = e.target.value
      activeValue = null
      sync()
    })
    root.addEventListener("change", (e) => { if (e.target.matches("[data-" + p + "-search]")) e.stopPropagation() })
    root.addEventListener("focusout", (e) => {
      if (isOpen && e.relatedTarget && !root.contains(e.relatedTarget)) open(false)
    })
    // composedPath: opening re-renders the label, so a click on the placeholder
    // text has a detached target by now - it still counts as inside
    document.addEventListener("click", (e) => { if (isOpen && !e.composedPath().includes(root)) open(false) })

    sync()
    const api = {
      hook: hook || null,
      // after a LiveView patch: adopt a genuine server change, then re-apply state
      refresh() {
        const changed = server.changed()
        if (changed !== null) selected = ordered(JSON.parse(changed))
        sync()
      },
    }
    root.__sdPicker = api
    return api
  }

  const initCombobox = (root, hook) => initPicker(root, "combobox", hook)
  const initSelect = (root) => initPicker(root, "select")

  // Command palettes' shortcuts: one window listener for all of them, so two
  // palettes on the same letter don't fight. Cmd/Ctrl+letter closes the open
  // one, else opens the last on the page (closing any other open dialog). The
  // listener goes when the last palette does (LiveView navigation).
  const palettes = new Set()
  function onPaletteKey(e) {
    if (!(e.metaKey || e.ctrlKey) || e.altKey || e.defaultPrevented) return
    const key = (e.key || "").toLowerCase()
    const mine = [...palettes]
      .filter((d) => d.isConnected && d.__sdShortcut === key)
      .sort((a, b) => (a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1))
    if (!mine.length) return
    e.preventDefault()
    const open = mine.find((d) => d.open)
    if (open) return open.close()
    document.querySelectorAll("dialog[open]").forEach((d) => d.close())
    mine[mine.length - 1].showModal()
  }
  function watchPalette(dialog, key) {
    dialog.__sdShortcut = key
    if (!key) return
    if (!palettes.size) window.addEventListener("keydown", onPaletteKey)
    palettes.add(dialog)
  }
  function unwatchPalette(dialog) {
    if (!palettes.delete(dialog)) return
    if (!palettes.size) window.removeEventListener("keydown", onPaletteKey)
  }

  // A command item with data-confirm closes its palette only once the prompt is
  // accepted. phoenix_html asks in its window click listener and stops the
  // click there when it's declined, so this window listener - added after it,
  // when the first palette initialises - only sees accepted clicks.
  let commandConfirmClose = false
  function closeCommandOnConfirm() {
    if (commandConfirmClose) return
    commandConfirmClose = true
    window.addEventListener("click", (e) => {
      const it = e.target instanceof Element && e.target.closest("[data-command-item][data-confirm]")
      const d = it && it.closest("dialog[data-command]")
      if (d && d.open && it.getAttribute("aria-disabled") !== "true") d.close()
    })
  }

  // <.command>: a searchable list in a dialog. Items are read live, so a
  // LiveView patch that changes them is picked up (refresh() re-applies the
  // filter and ARIA). `data-shortcut` is the Cmd/Ctrl letter that toggles it
  // ("" for none; no attribute = "k"). destroy() drops its shortcut.
  //
  // Server search (`data-on-search`): no filtering here. Typing pushes the
  // trimmed text, `data-search-debounce` ms (250) after the last keystroke, as
  // that event with { id, query } (pushEventTo `phx-target` when set), and
  // dispatches `shadcn:command-search` with the same detail (a dead view
  // answers that itself). The server renders its items and echoes the text
  // they answer as `data-query`; they count only while it matches the input,
  // so a reply to older text never shows as current. States: hint (nothing
  // typed), busy (spinner, aria-busy on the list; what was on screen - the
  // hint, the empty text or the results - stays, dimmed), empty, results (first
  // one active). With no rows on screen the list itself is hidden. Each
  // answer's count goes to the polite status region. Opening clears the input
  // and pushes an empty search.
  function initCommand(dialog, hook) {
    if (dialog.__sdCommand) {
      if (hook) dialog.__sdCommand.hook = hook
      return dialog.__sdCommand
    }
    if (!dialog.id) dialog.id = "sd-cmd-" + (++a11yUid)
    closeCommandOnConfirm()
    const listId = dialog.id + "-list"
    const search = () => dialog.querySelector("[data-command-search]")
    const items = () => [...dialog.querySelectorAll("[data-command-item]")]
    // the rows the arrow keys move through: shown and not disabled
    const visible = () => items().filter((it) =>
      !it.parentElement.classList.contains("hidden") && it.getAttribute("aria-disabled") !== "true")
    const server = () => dialog.hasAttribute("data-on-search")
    let active = -1

    // a11y: combobox-style palette over a listbox of options
    const wire = () => {
      const listEl = dialog.querySelector("[data-command-list]")
      const input = search()
      if (listEl) { listEl.id = listId; listEl.setAttribute("role", "listbox") }
      if (input) {
        input.setAttribute("role", "combobox")
        input.setAttribute("aria-controls", listId)
        input.setAttribute("aria-expanded", "true")
        input.setAttribute("aria-autocomplete", "list")
        if (!input.getAttribute("aria-label")) input.setAttribute("aria-label", "Search commands")
      }
      items().forEach((it, i) => {
        if (!it.id) it.id = listId + "-opt-" + i
        it.setAttribute("role", "option")
      })
    }
    // i = null clears the active row (a pending server search)
    const setActive = (i) => {
      const vis = visible()
      const input = search()
      // .is-active is the theme's highlight (.command-item.is-active), not a
      // Tailwind utility: apps don't generate utilities found only in this file
      items().forEach((it) => { it.classList.remove("is-active"); it.setAttribute("aria-selected", "false") })
      if (!vis.length || i === null) { active = -1; input && input.removeAttribute("aria-activedescendant"); return }
      active = (i + vis.length) % vis.length
      const el = vis[active]
      el.classList.add("is-active")
      el.setAttribute("aria-selected", "true")
      el.scrollIntoView({ block: "nearest" })
      input && input.setAttribute("aria-activedescendant", el.id)
    }
    const filter = () => {
      const input = search()
      const ql = (input ? input.value : "").trim().toLowerCase()
      let total = 0
      items().forEach((it) => {
        const m = it.textContent.toLowerCase().includes(ql)
        it.parentElement.classList.toggle("hidden", !m)
        if (m) total++
      })
      dialog.querySelectorAll("[data-group]").forEach((g) => {
        let el = g.nextElementSibling, vis = false
        while (el && !el.hasAttribute("data-group")) {
          if (!el.classList.contains("hidden")) vis = true
          el = el.nextElementSibling
        }
        g.classList.toggle("hidden", !vis)
      })
      const empty = dialog.querySelector("[data-command-empty]")
      if (empty) empty.classList.toggle("hidden", total > 0)
      setActive(0)
    }

    // ---- server search
    const norm = (s) => (s || "").trim()
    let timer = null
    let lastPushed = null   // the text of the last search pushed
    let onScreen = "hint"   // hint, empty or results: what shows (kept while busy)
    let busy = false
    let activeFor = null    // the answer the active row belongs to
    let announced = null    // the answer last announced
    const part = (name) => dialog.querySelector("[data-command-" + name + "]")
    const show = (name, on) => { const el = part(name); if (el) el.classList.toggle("hidden", !on) }
    const announce = (text) => {
      const el = part("status")
      if (!el) return
      // a trailing no-break space alternates, so the same words announce again
      el.textContent = text ? text + (el.textContent.endsWith(" ") ? "" : " ") : ""
    }
    const debounce = () => {
      const ms = parseInt(dialog.dataset.searchDebounce, 10)
      return ms >= 0 ? ms : 250
    }
    const push = (text) => {
      clearTimeout(timer)
      timer = null
      lastPushed = text
      const detail = { id: dialog.id, query: text }
      dialog.dispatchEvent(new CustomEvent("shadcn:command-search", { bubbles: true, detail }))
      const h = api.hook
      const event = dialog.dataset.onSearch
      if (!h || !event) return
      const target = dialog.getAttribute("phx-target")
      const sent = target ? h.pushEventTo(target, event, detail) : h.pushEvent(event, detail)
      // not connected: the search stays busy until the next one
      if (sent && typeof sent.catch === "function") sent.catch(() => {})
    }
    const syncServer = () => {
      wire()
      const input = search()
      const q = norm(input && input.value)
      const answered = dialog.getAttribute("data-query")
      const current = answered !== null && norm(answered) === q
      const count = items().length
      const state = current ? (count ? "results" : q ? "empty" : "hint") : q ? "busy" : "hint"
      // busy keeps what was on screen (dimmed by the theme) until the answer
      if (state !== "busy") onScreen = state
      busy = state === "busy"
      const shown = onScreen === "results"
      const listEl = part("list")
      dialog.querySelectorAll("[data-command-list] > li").forEach((li) => li.classList.toggle("hidden", !shown))
      if (listEl) {
        busy ? listEl.setAttribute("aria-busy", "true") : listEl.removeAttribute("aria-busy")
        // no rows on screen, no list: not even its padding under the input
        const open = shown && count > 0
        listEl.classList.toggle("hidden", !open)
        if (input) input.setAttribute("aria-expanded", String(open))
      }
      show("spinner", busy)
      show("hint", onScreen === "hint")
      show("empty", onScreen === "empty")
      if (state === "results") {
        // new results start at the first row; a re-render of the same keeps it
        setActive(activeFor === answered ? Math.max(active, 0) : 0)
        activeFor = answered
      } else {
        setActive(null)
        activeFor = null
      }
      if (state === "results" || state === "empty") {
        if (announced !== answered) {
          const empty = part("empty")
          announce(state === "results"
            ? count + (count === 1 ? " result" : " results")
            : norm(empty && empty.textContent) || "No results")
          announced = answered
        }
      } else if (state === "hint") {
        announce("")
        announced = null
      }
    }
    const searchNow = () => {
      const q = norm(search().value)
      clearTimeout(timer)
      timer = null
      if (q !== lastPushed) timer = setTimeout(() => push(q), debounce())
    }

    // what's in the box: a patch empties it while it isn't in use (the keyboard
    // away), since the server renders it empty. Put back in refresh().
    let typed = ""

    wire()
    // backdrop click is handled by the module-level dialog listener at the top
    // Only a real open (the attribute added) resets the palette: LiveView sets
    // `open` again, unchanged, when it unlocks the dialog after a slow reply to
    // a pushed search, and that must not clear what's being typed.
    const observer = new MutationObserver((records) => {
      const input = search()
      const toggled = records.filter((r) => r.attributeName === "open")
      if (dialog.open && input && toggled.some((r) => r.oldValue === null)) {
        // from a list's switch, or back from a result: the words come with it
        const { words = "", keyboard = true } = dialog.__sdSeed || {}
        delete dialog.__sdSeed
        input.value = typed = words
        if (server()) { push(norm(words)); syncServer() } else filter()
        if (keyboard) input.focus()
      } else if (!dialog.open && toggled.length) {
        clearTimeout(timer)
        timer = null
      }
      // a dead view answers by setting data-query (LiveView patches run refresh())
      if (records.some((r) => r.attributeName === "data-query") && server()) syncServer()
    })
    observer.observe(dialog, { attributes: true, attributeOldValue: true, attributeFilter: ["open", "data-query"] })
    dialog.addEventListener("input", (e) => {
      if (!e.target.matches("[data-command-search]")) return
      typed = e.target.value
      if (!server()) return filter()
      syncServer()
      searchNow()
    })
    dialog.addEventListener("keydown", (e) => {
      if (!e.target.matches("[data-command-search]")) return
      if (e.key === "ArrowDown") { e.preventDefault(); if (!busy) setActive(active + 1) }
      else if (e.key === "ArrowUp") { e.preventDefault(); if (!busy) setActive(active - 1) }
      else if (e.key === "Enter") { e.preventDefault(); const v = visible(); if (v[active]) v[active].click() }
    })
    dialog.addEventListener("mousemove", (e) => {
      if (busy) return
      const i = visible().indexOf(e.target.closest("[data-command-item]"))
      if (i >= 0 && i !== active) setActive(i)
    })
    // choosing an item closes the palette; its link or form still runs. A
    // disabled item does nothing; one with data-confirm closes once accepted
    // (closeCommandOnConfirm).
    dialog.addEventListener("click", (e) => {
      const it = e.target.closest("[data-command-item]")
      if (!it || it.getAttribute("aria-disabled") === "true" || it.hasAttribute("data-confirm")) return
      dialog.close()
    })
    watchPalette(dialog, dialog.hasAttribute("data-shortcut") ? dialog.dataset.shortcut.toLowerCase() : "k")
    const api = {
      hook: hook || null,
      refresh() {
        const input = search()
        if (dialog.open && input && input.value !== typed && document.activeElement !== input) input.value = typed
        if (server()) syncServer()
        else { wire(); if (dialog.open) filter() }
      },
      destroy() {
        unwatchPalette(dialog)
        observer.disconnect()
        clearTimeout(timer)
        delete dialog.__sdCommand
      },
    }
    if (server()) syncServer()
    dialog.__sdCommand = api
    return api
  }

  // <.command_menu>: a searchable dropdown anchored to its trigger (shadcn's
  // Popover + Command). The panel (popover="manual") opens in the top layer,
  // so nothing clips it, placed from the trigger's box: below it (side
  // "right": beside it), flipped above (left) when there's more room there,
  // kept inside the window, following the trigger as anything scrolls and
  // closing once it's out of view. Below 48rem it's a bottom drawer instead
  // (data-mode="drawer", a dimmed backdrop, the page doesn't scroll).
  //
  // The trigger is the menu's own [data-command-menu-trigger] button, or the
  // element whose id is data-trigger (anywhere on the page: the app shell's
  // heading). Listeners are on the document and look nodes up on use, so a
  // LiveView patch that replaces them keeps working; refresh() (the hook's
  // updated()) re-applies the open state, placement, filter and ARIA.
  //
  // Rows are read once per refresh into a table: id, parent, the row's own
  // text (label, description, data-keywords: lower case, accents dropped)
  // and its path text (its own and every ancestor's). A row shows when every
  // word typed starts a word of its path ("dal" finds "North Dallas", "2"
  // doesn't find "1.2"), so a location matches its brand's name too; an
  // ancestor of a shown row shows for context (data-context, muted; the arrow
  // keys skip it, a click still chooses it). Rows are
  // hidden with the hidden attribute (one style recalc for hundreds of rows).
  const MENU_DRAWER = "(width < 48rem), (height < 31.25rem) and (pointer: coarse)"
  let menuConfirmClose = false
  function closeMenuOnConfirm() {
    if (menuConfirmClose) return
    menuConfirmClose = true
    // after phoenix_html's own window listener, which stops a declined click
    window.addEventListener("click", (e) => {
      const it = e.target instanceof Element && e.target.closest("[data-command-menu-item][data-confirm]")
      const root = it && it.closest("[data-command-menu]")
      if (root && root.__sdCommandMenu && it.getAttribute("aria-disabled") !== "true") root.__sdCommandMenu.close(true)
    })
  }
  // words: split at spaces and separators, not dots ("1.2", "St.")
  const MENU_SPLIT = /[\s,;:/|()&·_-]+/
  const fold = (s) => (s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase()

  function initCommandMenu(root, hook) {
    if (root.__sdCommandMenu) {
      if (hook) root.__sdCommandMenu.hook = hook
      return root.__sdCommandMenu
    }
    closeMenuOnConfirm()
    const panel = () => root.querySelector("[data-command-menu-panel]")
    const search = () => root.querySelector("[data-command-menu-search]")
    const list = () => root.querySelector('[role="listbox"]')
    const trigger = () => root.dataset.trigger
      ? document.getElementById(root.dataset.trigger)
      : root.querySelector("[data-command-menu-trigger]")
    const items = () => [...root.querySelectorAll("[data-command-menu-item]")]
    let isOpen = false
    let rows = []          // [{ el, parent, path }] in order
    let active = null      // the active row element
    let query = ""
    let announceTimer = null

    const enabled = (el) => !el.hidden && el.getAttribute("aria-disabled") !== "true"
    const visible = () => rows.map((r) => r.el).filter(enabled)

    // ---- the row table
    const read = () => {
      const byId = new Map()
      rows = items().map((el) => {
        const own = fold(el.textContent + " " + (el.getAttribute("data-keywords") || ""))
        const row = { el, id: el.id, parent: el.getAttribute("data-parent"), own, path: null }
        if (el.id) byId.set(el.id, row)
        return row
      })
      const pathOf = (row, seen) => {
        if (row.path !== null) return row.path
        const up = row.parent && byId.get(row.parent)
        row.path = up && !seen.has(up) ? pathOf(up, seen.add(row)) + " " + row.own : row.own
        return row.path
      }
      rows.forEach((r) => {
        r.words = pathOf(r, new Set()).split(MENU_SPLIT).filter(Boolean)
        r.up = r.parent ? byId.get(r.parent) || null : null
      })
    }

    const wire = () => {
      const t = trigger()
      const p = panel()
      if (t && p) {
        t.setAttribute("aria-haspopup", "dialog")
        t.setAttribute("aria-controls", p.id)
        t.setAttribute("aria-expanded", String(isOpen))
      }
    }

    const setActive = (el, scroll) => {
      const input = search()
      rows.forEach((r) => { r.el.classList.remove("is-active"); r.el.removeAttribute("data-active") })
      active = el || null
      if (!active) { input && input.removeAttribute("aria-activedescendant"); return }
      active.classList.add("is-active")
      active.setAttribute("data-active", "")
      input && input.setAttribute("aria-activedescendant", active.id)
      if (scroll) active.scrollIntoView({ block: scroll === "center" ? "center" : "nearest" })
    }

    const announce = (n) => {
      clearTimeout(announceTimer)
      const status = root.querySelector("[data-command-menu-status]")
      if (!status) return
      announceTimer = setTimeout(() => {
        const empty = root.querySelector("[data-command-menu-empty]")
        const text = n ? n + (n === 1 ? " result" : " results") : (empty && empty.textContent.trim()) || "No results"
        // a trailing no-break space alternates, so the same words announce again
        status.textContent = text + (status.textContent.endsWith(" ") ? "" : " ")
      }, 400)
    }

    // filter: words typed -> hidden / data-context; returns the first match
    const filter = () => {
      const words = fold(query).split(MENU_SPLIT).filter(Boolean)
      let first = null
      let shown = 0
      if (!words.length) {
        rows.forEach((r) => { r.el.hidden = false; r.el.removeAttribute("data-context") })
        shown = rows.length
      } else {
        const show = new Set()
        const match = new Set()
        rows.forEach((r) => {
          if (!words.every((w) => r.words.some((t) => t.startsWith(w)))) return
          match.add(r)
          for (let a = r; a && !show.has(a); a = a.up) show.add(a)
        })
        rows.forEach((r) => {
          r.el.hidden = !show.has(r)
          r.el.toggleAttribute("data-context", show.has(r) && !match.has(r))
          if (!first && match.has(r) && enabled(r.el)) first = r.el
        })
        shown = match.size
      }
      root.querySelectorAll("[data-command-menu-group]").forEach((g) => {
        g.hidden = !g.querySelector("[data-command-menu-item]:not([hidden])")
      })
      const empty = root.querySelector("[data-command-menu-empty]")
      if (empty) empty.hidden = shown > 0
      const l = list()
      if (l) l.hidden = shown === 0
      return { first, shown }
    }

    // ---- placement
    const drawer = () => window.matchMedia(MENU_DRAWER).matches
    // sizes from layout (offset*), not the box on screen: the panel is
    // scaled to 95% while it animates in
    const place = () => {
      const p = panel()
      const t = trigger()
      if (!p || !t) return
      if (p.getAttribute("data-mode") === "drawer") {
        p.style.left = p.style.top = p.style.minWidth = p.style.maxHeight = p.style.translate = ""
        return
      }
      const r = t.getBoundingClientRect()
      const vw = document.documentElement.clientWidth
      const vh = document.documentElement.clientHeight
      const gap = 4
      const edge = 8
      const right = root.dataset.side === "right"
      const end = root.dataset.align === "end"
      p.style.translate = ""
      if (right) {
        p.style.minWidth = ""
        p.style.maxHeight = Math.max(160, vh - 2 * edge) + "px"
        const s = { width: p.offsetWidth, height: p.offsetHeight }
        const roomR = vw - edge - r.right - gap
        const roomL = r.left - gap - edge
        const left = s.width <= roomR || roomR >= roomL
        p.setAttribute("data-placement", left ? "right" : "left")
        let x = left ? r.right + gap : r.left - gap - s.width
        x = Math.max(edge, Math.min(x, vw - edge - s.width))
        let y = end ? r.bottom - s.height : r.top
        y = Math.max(edge, Math.min(y, vh - edge - s.height))
        p.style.left = x + "px"
        p.style.top = y + "px"
        return
      }
      p.style.minWidth = Math.round(r.width) + "px"
      const below = vh - edge - r.bottom - gap
      const above = r.top - gap - edge
      p.style.maxHeight = Math.max(below, above) + "px"
      let s = { width: p.offsetWidth, height: p.offsetHeight }
      const down = s.height <= below || below >= above
      p.style.maxHeight = (down ? below : above) + "px"
      s = { width: p.offsetWidth, height: p.offsetHeight }
      p.setAttribute("data-placement", down ? "bottom" : "top")
      let x = end ? r.right - s.width : r.left
      if (x < edge || x + s.width > vw - edge) x = end ? r.left : r.right - s.width
      x = Math.max(edge, Math.min(x, vw - edge - s.width))
      p.style.left = x + "px"
      p.style.top = (down ? r.bottom + gap : r.top - gap - s.height) + "px"
    }

    // scrolling (any scroll region; capture sees them all) and resizing move
    // the trigger: the panel follows, or closes when the trigger is gone
    const onMove = (e) => {
      const p = panel()
      const t = trigger()
      if (!isOpen || !p || !t) return
      if (e.type === "scroll" && e.target instanceof Node && p.contains(e.target)) return
      if (p.getAttribute("data-mode") === "drawer") {
        if (e.type === "resize" && !drawer()) close(false)
        return
      }
      if (e.type === "resize" && drawer()) return close(false)
      if (inView(t)) place()
      else close(p.contains(document.activeElement))
    }
    // a press outside the panel and the trigger closes it (in the drawer, a
    // press on its backdrop lands on the panel itself, outside its box)
    const onPress = (e) => {
      const p = panel()
      const t = trigger()
      if (!isOpen || !p) return
      const target = e.target instanceof Node ? e.target : null
      if (t && target && t.contains(target)) return
      if (target && p.contains(target) && target !== p) return
      if (target === p) {
        const b = p.getBoundingClientRect()
        if (e.clientX >= b.left && e.clientX <= b.right && e.clientY >= b.top && e.clientY <= b.bottom) return
      }
      close(false)
    }
    const listen = (on) => {
      const m = on ? "addEventListener" : "removeEventListener"
      window[m]("scroll", onMove, { capture: true, passive: true })
      window[m]("resize", onMove)
      document[m]("pointerdown", onPress, true)
    }

    const sync = () => {
      const p = panel()
      wire()
      if (!p) return
      const showing = p.matches(":popover-open")
      if (isOpen && !showing) p.showPopover()
      if (!isOpen && showing) p.hidePopover()
      if (isOpen) place()
    }

    const open = (how) => {
      const p = panel()
      if (!p || isOpen) return
      // one command menu open at a time
      document.querySelectorAll("[data-command-menu]").forEach((m) => {
        if (m !== root && m.__sdCommandMenu) m.__sdCommandMenu.close(false)
      })
      isOpen = true
      p.setAttribute("data-mode", drawer() ? "drawer" : "popover")
      query = ""
      const input = search()
      if (input) input.value = ""
      read()
      filter()
      const l = list()
      if (l) l.scrollTop = 0
      sync()
      listen(true)
      const current = rows.find((r) => r.el.hasAttribute("data-current") && enabled(r.el))
      const pick = how === "last" ? visible().slice(-1)[0] : (current && current.el) || visible()[0]
      setActive(pick, current && how !== "last" ? "center" : "nearest")
      // the drawer doesn't focus the search box: a phone's keyboard would
      // cover the list until it's tapped
      if (p.getAttribute("data-mode") === "drawer") p.focus({ preventScroll: true })
      else if (input) input.focus({ preventScroll: true })
    }

    const close = (refocus) => {
      if (!isOpen) return
      isOpen = false
      listen(false)
      clearTimeout(announceTimer)
      sync()
      setActive(null)
      const t = trigger()
      if (refocus && t && t.isConnected) t.focus({ preventScroll: true })
    }

    // while searching, the keys step through the matches (context rows are
    // there to read, and to click)
    const move = (by) => {
      const vis = visible().filter((el) => !el.hasAttribute("data-context"))
      if (!vis.length) return
      let i = vis.indexOf(active)
      if (i < 0) i = by > 0 ? -1 : vis.length
      const step = Math.abs(by) === 1
      i = step ? (i + by + vis.length) % vis.length : Math.max(0, Math.min(vis.length - 1, i + by))
      setActive(vis[i], "nearest")
    }

    // ---- events
    const onTriggerClick = (e) => {
      const t = trigger()
      if (!t || !(e.target instanceof Node) || !t.contains(e.target)) return
      e.preventDefault()
      isOpen ? close(false) : open()
    }
    const onTriggerKey = (e) => {
      const t = trigger()
      if (!t || e.target !== t) return
      if (e.key === "ArrowDown" || e.key === "ArrowUp") {
        e.preventDefault()
        if (!isOpen) open(e.key === "ArrowUp" ? "last" : null)
      } else if (e.key === "Escape" && isOpen) {
        e.preventDefault()
        close(true)
      }
    }
    document.addEventListener("click", onTriggerClick)
    document.addEventListener("keydown", onTriggerKey)

    root.addEventListener("input", (e) => {
      if (!e.target.matches("[data-command-menu-search]")) return
      query = e.target.value
      const l = list()
      if (l) l.scrollTop = 0
      const { first, shown } = filter()
      setActive(query.trim() ? first : visible()[0], "nearest")
      if (query.trim()) announce(shown)
      if (isOpen) place()
    })
    root.addEventListener("keydown", (e) => {
      const p = panel()
      if (!p || !p.contains(e.target)) return
      if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); close(true); return }
      if (e.key === "Tab") { close(false); return }
      // typing on the drawer (focused, not its search box) goes to the search
      if (e.target === p && e.key.length === 1 && !e.metaKey && !e.ctrlKey && !e.altKey) {
        const input = search()
        if (input) input.focus({ preventScroll: true })
        return
      }
      if (e.key === "ArrowDown") { e.preventDefault(); move(1) }
      else if (e.key === "ArrowUp") { e.preventDefault(); move(-1) }
      else if (e.key === "PageDown") { e.preventDefault(); move(10) }
      else if (e.key === "PageUp") { e.preventDefault(); move(-10) }
      else if (e.key === "Enter" && !e.isComposing) {
        e.preventDefault()
        if (active && enabled(active)) active.click()
      }
    })
    root.addEventListener("mousemove", (e) => {
      const it = e.target instanceof Element && e.target.closest("[data-command-menu-item]")
      if (it && it !== active && enabled(it)) setActive(it)
    })
    // choosing a row closes the menu; its link, form or phx-click still runs.
    // A disabled row does nothing; one with data-confirm closes once accepted.
    root.addEventListener("click", (e) => {
      const it = e.target instanceof Element && e.target.closest("[data-command-menu-item]")
      if (!it || !panel() || !panel().contains(it)) return
      if (it.getAttribute("aria-disabled") === "true") { e.preventDefault(); return }
      if (it.hasAttribute("data-confirm")) return
      close(!it.matches("a[href]"))
    })
    // focus leaving the panel and the trigger (Tab, a click elsewhere) closes it
    root.addEventListener("focusout", (e) => {
      const p = panel()
      const t = trigger()
      const to = e.relatedTarget
      if (!isOpen || !p || !to) return
      if (p.contains(to) || (t && t.contains(to))) return
      close(false)
    })

    const api = {
      hook: hook || null,
      open,
      close,
      isOpen: () => isOpen,
      refresh() {
        // a patch may have replaced rows, dropped hidden / data-active, or
        // re-rendered the trigger: rebuild and re-apply
        read()
        if (!isOpen) { wire(); return }
        const keep = active && active.id
        filter()
        sync()
        const again = keep && document.getElementById(keep)
        setActive(again && enabled(again) ? again : visible()[0])
      },
      destroy() {
        listen(false)
        clearTimeout(announceTimer)
        document.removeEventListener("click", onTriggerClick)
        document.removeEventListener("keydown", onTriggerKey)
        delete root.__sdCommandMenu
      },
    }
    read()
    wire()
    root.__sdCommandMenu = api
    return api
  }

  function initOtp(root) {
    const slots = [...root.querySelectorAll(".otp-slot")]
    if (!root.getAttribute("role")) root.setAttribute("role", "group")
    if (!root.getAttribute("aria-label")) root.setAttribute("aria-label", "One-time code")
    slots.forEach((s, i) => {
      if (!s.getAttribute("aria-label")) s.setAttribute("aria-label", "Digit " + (i + 1) + " of " + slots.length)
      s.addEventListener("input", () => {
        s.value = s.value.replace(/\D/g, "").slice(0, 1)
        if (s.value && slots[i + 1]) slots[i + 1].focus()
      })
      s.addEventListener("keydown", (e) => {
        if (e.key === "Backspace" && !s.value && slots[i - 1]) slots[i - 1].focus()
      })
      s.addEventListener("paste", (e) => {
        e.preventDefault()
        const digits = (e.clipboardData.getData("text") || "").replace(/\D/g, "").split("")
        slots.forEach((sl, j) => { if (digits[j] != null) sl.value = digits[j] })
        ;(slots.find((sl) => !sl.value) || slots[slots.length - 1]).focus()
      })
    })
  }

  function initContextMenu() {
    const menu = document.querySelector("[data-context-menu]")
    const trigger = document.querySelector("[data-context-menu-trigger]")
    if (!menu || !trigger) return
    menu.setAttribute("role", "menu")
    menu.querySelectorAll("button").forEach((b) => b.setAttribute("role", "menuitem"))
    const hide = () => menu.classList.add("hidden")
    const showAt = (x, y) => {
      menu.classList.remove("hidden")
      menu.style.left = Math.min(x, window.innerWidth - menu.offsetWidth - 8) + "px"
      menu.style.top = Math.min(y, window.innerHeight - menu.offsetHeight - 8) + "px"
      const first = menu.querySelector("button"); if (first) first.focus()
    }
    trigger.addEventListener("contextmenu", (e) => { e.preventDefault(); showAt(e.clientX, e.clientY) })
    menu.addEventListener("keydown", (e) => {
      const btns = [...menu.querySelectorAll("button")]
      const i = btns.indexOf(document.activeElement)
      if (e.key === "Escape") { hide(); trigger.focus() }
      else if (e.key === "ArrowDown") { e.preventDefault(); (btns[i + 1] || btns[0]).focus() }
      else if (e.key === "ArrowUp") { e.preventDefault(); (btns[i - 1] || btns[btns.length - 1]).focus() }
    })
    document.addEventListener("click", hide)
    document.addEventListener("scroll", hide, true)
    window.addEventListener("blur", hide)
    menu.querySelectorAll("button").forEach((b) => b.addEventListener("click", hide))
  }

  function buildCalendar(container, opts) {
    opts = opts || {}
    container.dataset.built = "1"
    const range = opts.mode === "range"
    const monthCount = opts.months || 1
    // the first month shown: the selection, else today kept inside min/max
    let view = new Date(opts.selected || opts.start ||
      (opts.min && opts.min > new Date() ? opts.min : opts.max && opts.max < new Date() ? opts.max : new Date()))
    view.setDate(1)
    let selected = opts.selected || null     // single mode
    const rng = { start: opts.start || null, end: opts.end || null } // range mode
    let hover = null                         // tentative end while picking a range
    let cells = []                           // { el, date } for in-place repaint
    let focusDate = opts.selected || opts.start || null // roving-tabindex target
    const today = new Date()
    const min = opts.min || null, max = opts.max || null
    const outOfBounds = (d) => (min && d < min) || (max && d > max)
    const months = ["January","February","March","April","May","June","July","August","September","October","November","December"]
    const same = (a, b) =>
      a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    const addMonths = (d, n) => new Date(d.getFullYear(), d.getMonth() + n, 1)
    const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)
    const shiftMonths = (d, n) => {
      const last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate()
      return new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last))
    }

    // returns null, or { endpoint, roundL, roundR } describing the range band at `date`
    const bandInfo = (date) => {
      if (!range || !rng.start) return null
      let lo = rng.start, hi = rng.end
      if (!hi) {
        if (hover) { lo = hover < rng.start ? hover : rng.start; hi = hover < rng.start ? rng.start : hover }
        else return same(date, rng.start) ? { endpoint: true, roundL: true, roundR: true } : null
      }
      if (date < lo || date > hi) return null
      const dow = date.getDay()
      const endpoint = rng.end ? same(date, lo) || same(date, hi) : same(date, rng.start)
      return { endpoint, roundL: same(date, lo) || dow === 0, roundR: same(date, hi) || dow === 6 }
    }

    const paint = () => {
      cells.forEach(({ el, date }) => {
        el.className = "cal-day"
        if (same(date, today)) el.classList.add("is-today")
        const info = bandInfo(date)
        if (info) {
          el.classList.add("in-band")
          if (info.endpoint) el.classList.add("is-selected")
          if (info.roundL) el.classList.add("band-l")
          if (info.roundR) el.classList.add("band-r")
        } else if (!range && same(date, selected)) {
          el.classList.add("is-selected")
        }
        el.setAttribute("aria-selected", el.classList.contains("is-selected") ? "true" : "false")
        if (outOfBounds(date)) el.setAttribute("aria-disabled", "true")
        else el.removeAttribute("aria-disabled")
      })
      // one tab stop per calendar: the focused date, else the selection, else today
      const stop =
        cells.find((c) => same(c.date, focusDate)) ||
        cells.find((c) => c.el.classList.contains("is-selected")) ||
        cells.find((c) => same(c.date, today)) ||
        cells[0]
      cells.forEach((c) => { c.el.tabIndex = c === stop ? 0 : -1 })
    }

    // Arrow keys move a day/week, Home/End to week edges, PageUp/PageDown a
    // month (Shift: a year); the view follows focus across months.
    const moveFocus = (nd) => {
      focusDate = nd
      const first = view
      const lastEnd = new Date(view.getFullYear(), view.getMonth() + monthCount, 0)
      if (nd < first) { view = new Date(nd.getFullYear(), nd.getMonth(), 1); render() }
      else if (nd > lastEnd) { view = addMonths(new Date(nd.getFullYear(), nd.getMonth(), 1), -(monthCount - 1)); render() }
      if (range && rng.start && !rng.end) hover = nd
      paint()
      const cell = cells.find((c) => same(c.date, nd))
      if (cell) cell.el.focus()
    }
    container.addEventListener("keydown", (e) => {
      const cell = cells.find((c) => c.el === e.target)
      if (!cell) return
      const d = cell.date
      const rtl = getComputedStyle(container).direction === "rtl"
      let nd = null
      switch (e.key) {
        case "ArrowLeft": nd = addDays(d, rtl ? 1 : -1); break
        case "ArrowRight": nd = addDays(d, rtl ? -1 : 1); break
        case "ArrowUp": nd = addDays(d, -7); break
        case "ArrowDown": nd = addDays(d, 7); break
        case "Home": nd = addDays(d, -d.getDay()); break
        case "End": nd = addDays(d, 6 - d.getDay()); break
        case "PageUp": nd = shiftMonths(d, e.shiftKey ? -12 : -1); break
        case "PageDown": nd = shiftMonths(d, e.shiftKey ? 12 : 1); break
        default: return
      }
      e.preventDefault()
      moveFocus(nd)
    })

    // The header's layout (arrows each side of the month, on its line) is the
    // theme's .cal-* rules, never Tailwind utilities written here: apps only
    // scan the package's lib for classes, so utilities in this file may not exist.
    const navBtn = (glyph, step, side) => {
      const b = document.createElement("button")
      b.type = "button"
      b.className = "btn btn-ghost btn-square btn-sm cal-nav " + side
      b.setAttribute("aria-label", step < 0 ? "Previous month" : "Next month")
      b.textContent = glyph
      b.addEventListener("click", (e) => {
        // stopPropagation so a parent popover's outside-click handler doesn't fire
        // after the re-render detaches the clicked button (which would close it)
        e.stopPropagation()
        view.setMonth(view.getMonth() + step)
        render()
      })
      return b
    }

    const renderMonth = (base) => {
      const wrap = document.createElement("div")
      const cap = document.createElement("div")
      cap.className = "cal-caption"
      cap.textContent = months[base.getMonth()] + " " + base.getFullYear()
      wrap.appendChild(cap)
      const grid = document.createElement("div")
      grid.className = "cal-grid"
      grid.setAttribute("role", "grid")
      grid.setAttribute("aria-label", cap.textContent)
      const fullDays = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
      ;["Su","Mo","Tu","We","Th","Fr","Sa"].forEach((d, i) => {
        const w = document.createElement("div")
        w.className = "cal-weekday"; w.textContent = d
        w.setAttribute("role", "columnheader"); w.setAttribute("aria-label", fullDays[i])
        grid.appendChild(w)
      })
      const firstDay = new Date(base.getFullYear(), base.getMonth(), 1).getDay()
      const days = new Date(base.getFullYear(), base.getMonth() + 1, 0).getDate()
      for (let i = 0; i < firstDay; i++) grid.appendChild(document.createElement("div"))
      for (let d = 1; d <= days; d++) {
        const date = new Date(base.getFullYear(), base.getMonth(), d)
        const cell = document.createElement("button")
        cell.type = "button"; cell.className = "cal-day"; cell.textContent = d
        cell.setAttribute("role", "gridcell")
        cell.setAttribute("aria-label", date.toLocaleDateString(undefined, { weekday: "long", year: "numeric", month: "long", day: "numeric" }))
        cell.addEventListener("click", () => {
          if (outOfBounds(date)) return
          focusDate = date
          if (range) {
            if (!rng.start || rng.end) { rng.start = date; rng.end = null; hover = null }
            else if (date < rng.start) { rng.end = rng.start; rng.start = date }
            else { rng.end = date }
            paint()
            if (opts.onSelect) opts.onSelect({ start: rng.start, end: rng.end })
          } else {
            selected = date; paint()
            if (opts.onSelect) opts.onSelect(date)
          }
        })
        if (range) {
          cell.addEventListener("mouseenter", () => {
            if (rng.start && !rng.end) { hover = date; paint() }
          })
        }
        cells.push({ el: cell, date })
        grid.appendChild(cell)
      }
      wrap.appendChild(grid)
      return wrap
    }

    const render = () => {
      container.replaceChildren()
      cells = []
      const outer = document.createElement("div")
      outer.className = "cal"
      const row = document.createElement("div")
      row.className = "cal-months"
      for (let i = 0; i < monthCount; i++) row.appendChild(renderMonth(addMonths(view, i)))
      outer.append(navBtn("‹", -1, "cal-prev"), row, navBtn("›", 1, "cal-next"))
      container.appendChild(outer)
      paint()
    }

    if (range) container.addEventListener("mouseleave", () => { if (hover) { hover = null; paint() } })
    render()
    return {
      // replace the range (range mode) and show its first month
      setRange(start, end) {
        rng.start = start || null; rng.end = end || null; hover = null
        focusDate = rng.start
        if (rng.start) view = new Date(rng.start.getFullYear(), rng.start.getMonth(), 1)
        render()
      },
      setSelected(date) {
        selected = date || null; focusDate = selected
        if (selected) view = new Date(selected.getFullYear(), selected.getMonth(), 1)
        render()
      },
      focus() {
        const cell = container.querySelector('.cal-day[tabindex="0"]')
        if (cell) cell.focus()
      },
    }
  }

  const parseIsoDate = (v) => {
    const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(v || "")
    return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null
  }
  const isoDate = (d) =>
    d ? d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") : ""

  // A trigger + popover panel whose open state survives LiveView patches: the
  // server always renders the panel `hidden`, so sync() re-applies `isOpen`.
  // Esc and an outside click close it; a keyboard open focuses `onOpenFocus`.
  // The panel floats in the top layer (see floatPanel), so a dialog or a
  // scrolling card doesn't clip it.
  function popoverState(root, trigger, panel, hooks) {
    let isOpen = false
    const float = floatPanel(root, () => panel, () => trigger, {
      onLost: (back) => { set(false); if (back) trigger.focus({ preventScroll: true }) },
    })
    const sync = () => {
      panel.classList.toggle("hidden", !isOpen)
      trigger.setAttribute("aria-haspopup", "dialog")
      trigger.setAttribute("aria-expanded", String(isOpen))
      float.sync(isOpen)
    }
    const set = (o, viaKeyboard) => {
      if (o === isOpen) return
      isOpen = o
      sync()
      if (!o && hooks.onClose) hooks.onClose()
      if (o && viaKeyboard && hooks.onOpenFocus) hooks.onOpenFocus()
    }
    root.addEventListener("click", (e) => {
      if (e.target.closest("[data-" + hooks.prefix + "-trigger]")) set(!isOpen, e.detail === 0)
    })
    root.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && isOpen) {
        e.preventDefault(); e.stopPropagation()
        set(false); root.querySelector("[data-" + hooks.prefix + "-trigger]").focus()
      }
    })
    document.addEventListener("click", (e) => { if (isOpen && !e.composedPath().includes(root)) set(false) })
    sync()
    return { set, sync, isOpen: () => isOpen }
  }

  // <.date_range>: popover range picker. Optional hidden inputs
  // [data-range-start] / [data-range-end] carry ISO dates (YYYY-MM-DD) and
  // dispatch input + change once a full range is committed (a day pair or a
  // [data-daterange-preset]). A half-picked range is dropped on close.
  function initDaterange(root) {
    if (root.__sdRange) return root.__sdRange
    const q = (s) => root.querySelector(s)
    const calEl = q("[data-calendar-range]")
    if (!calEl) return null
    const placeholder = root.dataset.placeholder ?? q("[data-daterange-label]").textContent.trim()
    const md = (d) => d.toLocaleDateString(undefined, { month: "short", day: "numeric" })
    const mdy = (d) => d.toLocaleDateString(undefined, { month: "short", day: "numeric", year: "numeric" })
    const server = serverValue(() => (root.dataset.start || "") + "/" + (root.dataset.end || ""))
    const fromKey = (k) => { const [s, e] = k.split("/"); return { start: parseIsoDate(s), end: parseIsoDate(e) } }
    let committed = fromKey(server.initial)
    if (!committed.start) {
      committed = {
        start: parseIsoDate((q("[data-range-start]") || {}).value),
        end: parseIsoDate((q("[data-range-end]") || {}).value),
      }
    }
    let draft = null // { start } while the second day is pending

    const render = () => {
      pop.sync()
      const label = q("[data-daterange-label]")
      const r = draft || committed
      label.classList.toggle("text-muted-foreground", !r.start)
      label.textContent = !r.start ? placeholder : r.end ? md(r.start) + " – " + mdy(r.end) : md(r.start) + " – …"
      const s = q("[data-range-start]"), e = q("[data-range-end]")
      if (s) s.value = isoDate(committed.start)
      if (e) e.value = isoDate(committed.end)
    }
    const commit = (start, end) => {
      draft = null
      committed = { start, end }
      pop.set(false)
      render()
      const key = isoDate(start) + "/" + isoDate(end)
      server.sent(key)
      const target = q("[data-range-start]") || q("[data-range-end]")
      if (target) emitChange(target)
      root.dispatchEvent(new CustomEvent("range-change", { bubbles: true, detail: { start: isoDate(start), end: isoDate(end) } }))
    }

    const cal = buildCalendar(calEl, {
      mode: "range",
      months: Number(root.dataset.months) || 2,
      start: committed.start,
      end: committed.end,
      onSelect: (sel) => {
        if (sel.start && sel.end) commit(sel.start, sel.end)
        else { draft = { start: sel.start, end: null }; render() }
      },
    })
    const pop = popoverState(root, q("[data-daterange-trigger]"), q("[data-daterange-panel]"), {
      prefix: "daterange",
      onOpenFocus: () => cal.focus(),
      onClose: () => { if (draft) { draft = null; cal.setRange(committed.start, committed.end); render() } },
    })
    root.addEventListener("click", (e) => {
      const b = e.target.closest("[data-daterange-preset]")
      if (!b) return
      let start = parseIsoDate(b.dataset.start), end = parseIsoDate(b.dataset.end)
      const days = Number(b.dataset.days)
      if (days > 0) {
        const now = new Date()
        end = new Date(now.getFullYear(), now.getMonth(), now.getDate())
        start = new Date(end.getFullYear(), end.getMonth(), end.getDate() - (days - 1))
      }
      if (!start || !end) return
      cal.setRange(start, end)
      commit(start, end)
      q("[data-daterange-trigger]").focus()
    })
    render()
    const api = {
      refresh() {
        const changed = server.changed()
        if (changed !== null) {
          committed = fromKey(changed); draft = null
          cal.setRange(committed.start, committed.end)
        }
        render()
      },
    }
    root.__sdRange = api
    return api
  }

  // Inline range calendar (<.range_calendar>). Optional hidden inputs
  // [data-range-start] / [data-range-end] carry ISO dates (YYYY-MM-DD) for
  // forms; they dispatch input + change so LiveView phx-change fires. A
  // "range-change" event with { start, end } bubbles from the root as well.
  function initRangeCalendar(root) {
    if (root.dataset.rcInit) return
    root.dataset.rcInit = "1"
    const mount = root.querySelector("[data-range-calendar-grid]") || root
    const startIn = root.querySelector("[data-range-start]")
    const endIn = root.querySelector("[data-range-end]")
    const set = (input, value) => {
      if (!input || input.value === value) return
      input.value = value
      emitChange(input)
    }
    buildCalendar(mount, {
      mode: "range",
      months: Number(root.dataset.months) || 1,
      start: parseIsoDate((startIn && startIn.value) || root.dataset.start),
      end: parseIsoDate((endIn && endIn.value) || root.dataset.end),
      onSelect: (sel) => {
        set(startIn, isoDate(sel.start))
        set(endIn, isoDate(sel.end))
        root.dispatchEvent(new CustomEvent("range-change", { bubbles: true, detail: { start: isoDate(sel.start), end: isoDate(sel.end) } }))
      },
    })
  }

  // <.date_picker>: a trigger + single-date calendar popover. The optional
  // [data-datepicker-input] carries an ISO date (YYYY-MM-DD; "" once cleared)
  // and dispatches input + change on each pick or Clear. render() writes the
  // value to the label, the input and the Clear footer, so refresh() can
  // restore them after a patch; a changed server value (data-value) wins.
  function initDatepicker(root) {
    if (root.__sdDate) return root.__sdDate
    const q = (s) => root.querySelector(s)
    const trigger = q("[data-datepicker-trigger]")
    const calEl = q("[data-datepicker-panel] [data-calendar]")
    if (!trigger || !calEl || !q("[data-datepicker-label]")) return null
    const placeholder = root.dataset.placeholder ?? q("[data-datepicker-label]").textContent.trim()
    const long = (d) => d.toLocaleDateString(undefined, { year: "numeric", month: "long", day: "numeric" })
    const server = serverValue(() => root.dataset.value || "")
    let value = parseIsoDate(server.initial) || parseIsoDate((q("[data-datepicker-input]") || {}).value)

    const render = () => {
      pop.sync()
      const label = q("[data-datepicker-label]")
      label.textContent = value ? long(value) : placeholder
      label.classList.toggle("text-muted-foreground", !value)
      const input = q("[data-datepicker-input]")
      if (input) input.value = isoDate(value)
      const footer = q("[data-datepicker-footer]")
      if (footer) footer.hidden = !value
    }
    const commit = (d) => {
      value = d
      pop.set(false)
      render()
      trigger.focus()
      const key = isoDate(value)
      server.sent(key)
      const input = q("[data-datepicker-input]")
      if (input) emitChange(input)
      root.dispatchEvent(new CustomEvent("date-change", { bubbles: true, detail: { value: key } }))
    }

    const cal = buildCalendar(calEl, {
      selected: value,
      min: parseIsoDate(root.dataset.min),
      max: parseIsoDate(root.dataset.max),
      onSelect: (d) => commit(d),
    })
    const pop = popoverState(root, trigger, q("[data-datepicker-panel]"), {
      prefix: "datepicker",
      onOpenFocus: () => cal.focus(),
    })
    root.addEventListener("click", (e) => {
      if (!e.target.closest("[data-datepicker-clear]")) return
      cal.setSelected(null)
      commit(null)
    })
    render()
    const api = {
      refresh() {
        const changed = server.changed()
        if (changed !== null) { value = parseIsoDate(changed); cal.setSelected(value) }
        render()
      },
    }
    root.__sdDate = api
    return api
  }

  // <.time_picker>: hour / minute (/ second) / AM-PM listbox columns in a
  // popover. State is { h, m, s } in 24-hour time; render() writes it to the
  // label, the options and the optional [data-timepicker-input] (ISO HH:MM or
  // HH:MM:SS), so refresh() can restore it after a patch. Every pick commits
  // and dispatches input + change. Up/Down pick in a column, Left/Right move
  // between columns, Enter closes.
  function initTimepicker(root) {
    if (root.__sdTime) return root.__sdTime
    const q = (s) => root.querySelector(s)
    const trigger = q("[data-timepicker-trigger]"), panel = q("[data-timepicker-panel]")
    if (!trigger || !panel) return null
    const twelve = root.dataset.hourCycle !== "24"
    const withSeconds = root.hasAttribute("data-seconds")
    const placeholder = root.dataset.placeholder ?? q("[data-timepicker-label]").textContent.trim()
    const pad = (n) => String(n).padStart(2, "0")
    const parse = (v) => {
      const m = /^(\d{2}):(\d{2})(?::(\d{2}))?/.exec(v || "")
      return m ? { h: +m[1], m: +m[2], s: +(m[3] || 0) } : null
    }
    const iso = (t) => (t ? pad(t.h) + ":" + pad(t.m) + (withSeconds ? ":" + pad(t.s) : "") : "")
    const h12 = (h) => (h % 12 === 0 ? 12 : h % 12)
    const label = (t) =>
      (twelve ? h12(t.h) : pad(t.h)) + ":" + pad(t.m) + (withSeconds ? ":" + pad(t.s) : "") +
      (twelve ? (t.h < 12 ? " AM" : " PM") : "")
    // The option value each column shows as selected for a time.
    const part = (key, t) =>
      key === "h" ? String(twelve ? h12(t.h) : t.h)
        : key === "m" ? String(t.m)
        : key === "s" ? String(t.s)
        : t.h < 12 ? "AM" : "PM"
    const cols = () => [...root.querySelectorAll("[data-time-col]")]
    const options = (col) => [...col.querySelectorAll("[role=option]")]
    const server = serverValue(() => root.dataset.value || "")
    let value = parse(server.initial) || parse((q("[data-timepicker-input]") || {}).value)

    const render = () => {
      pop.sync()
      const l = q("[data-timepicker-label]")
      l.textContent = value ? label(value) : placeholder
      l.classList.toggle("text-muted-foreground", !value)
      const input = q("[data-timepicker-input]")
      if (input) input.value = iso(value)
      cols().forEach((col) => {
        const sel = value && part(col.dataset.timeCol, value)
        const opts = options(col)
        const stop = opts.find((o) => o.dataset.value === sel) || opts[0]
        opts.forEach((o) => {
          o.setAttribute("aria-selected", String(o.dataset.value === sel))
          o.tabIndex = o === stop ? 0 : -1
        })
      })
    }
    // Scroll each column so its selected option sits at the top (on open).
    const alignColumns = () =>
      cols().forEach((col) => {
        const sel = col.querySelector("[aria-selected=true]")
        col.scrollTop = sel ? sel.offsetTop - col.firstElementChild.offsetTop : 0
      })
    const pick = (key, raw) => {
      const t = value ? { ...value } : { h: 0, m: 0, s: 0 }
      if (key === "h") {
        const n = +raw
        t.h = twelve ? (n % 12) + (t.h >= 12 ? 12 : 0) : n
      } else if (key === "m") t.m = +raw
      else if (key === "s") t.s = +raw
      else if (raw === "AM" && t.h >= 12) t.h -= 12
      else if (raw === "PM" && t.h < 12) t.h += 12
      value = t
      render()
      const key2 = iso(value)
      server.sent(key2)
      const input = q("[data-timepicker-input]")
      if (input) emitChange(input)
      root.dispatchEvent(new CustomEvent("time-change", { bubbles: true, detail: { value: key2 } }))
    }

    const pop = popoverState(root, trigger, panel, {
      prefix: "timepicker",
      onOpenFocus: () => {
        alignColumns()
        const c = cols()[0]
        if (c) c.querySelector("[tabindex='0']").focus({ preventScroll: true })
      },
    })
    // After popoverState's own root listener, so a pointer open sees isOpen.
    root.addEventListener("click", (e) => {
      if (e.target.closest("[data-timepicker-trigger]") && pop.isOpen()) alignColumns()
    })
    root.addEventListener("click", (e) => {
      const o = e.target.closest("[data-time-col] [role=option]")
      if (!o) return
      pick(o.closest("[data-time-col]").dataset.timeCol, o.dataset.value)
      o.scrollIntoView({ block: "nearest" })
    })
    panel.addEventListener("keydown", (e) => {
      const o = e.target.closest("[role=option]")
      if (!o) return
      const col = o.closest("[data-time-col]"), opts = options(col), i = opts.indexOf(o)
      const all = cols(), c = all.indexOf(col)
      let next = null
      if (e.key === "ArrowDown") next = opts[Math.min(i + 1, opts.length - 1)]
      else if (e.key === "ArrowUp") next = opts[Math.max(i - 1, 0)]
      else if (e.key === "Home") next = opts[0]
      else if (e.key === "End") next = opts[opts.length - 1]
      else if (e.key === "ArrowRight" || e.key === "ArrowLeft") {
        const to = all[c + (e.key === "ArrowRight" ? 1 : -1)]
        if (to) { e.preventDefault(); to.querySelector("[tabindex='0']").focus() }
        return
      } else if (e.key === "Enter") {
        e.preventDefault()
        if (o.getAttribute("aria-selected") !== "true") pick(col.dataset.timeCol, o.dataset.value)
        pop.set(false); trigger.focus()
        return
      } else if (e.key === " ") {
        e.preventDefault(); pick(col.dataset.timeCol, o.dataset.value)
        return
      } else return
      e.preventDefault()
      pick(col.dataset.timeCol, next.dataset.value)
      next.focus()
      next.scrollIntoView({ block: "nearest" })
    })
    render()
    const api = {
      refresh() {
        const changed = server.changed()
        if (changed !== null) value = parse(changed)
        render()
      },
    }
    root.__sdTime = api
    return api
  }

  // The look of what this builds is the theme's .dt-* rules: apps don't
  // generate Tailwind utilities found only in this file.
  // SHOWCASE ONLY: renders a fixed demo dataset for the docs gallery. In a real
  // app use ShadcnDaisyui.CoreComponents.table/1 with LiveView-driven sorting,
  // filtering, and pagination (phx-click events) instead of this hook.
  function initDataTable(root) {
    const data = [
      { status: "Success", email: "ken99@example.com", amount: 316 },
      { status: "Success", email: "abe45@example.com", amount: 242 },
      { status: "Processing", email: "monserrat44@example.com", amount: 837 },
      { status: "Failed", email: "carmella@example.com", amount: 721 },
      { status: "Success", email: "jason78@example.com", amount: 450 },
      { status: "Processing", email: "sara.cruz@example.com", amount: 129 },
      { status: "Success", email: "will.smith@example.com", amount: 512 },
      { status: "Failed", email: "noah99@example.com", amount: 98 },
    ]
    const body = root.querySelector("[data-dt-body]")
    const info = root.querySelector("[data-dt-info]")
    const filterEl = root.querySelector("[data-dt-filter]")
    const prev = root.querySelector("[data-dt-prev]")
    const next = root.querySelector("[data-dt-next]")
    const resetBtn = root.querySelector("[data-dt-reset]")
    const facetWrap = root.querySelector("[data-dt-facet]")
    const facetTrigger = root.querySelector("[data-dt-facet-trigger]")
    const facetPanel = root.querySelector("[data-dt-facet-panel]")
    const facetList = root.querySelector("[data-dt-facet-list]")
    const facetBadges = root.querySelector("[data-dt-facet-badges]")
    const facetClear = root.querySelector("[data-dt-facet-clear]")
    const facetClearBtn = root.querySelector("[data-dt-facet-clear-btn]")
    const pageSize = 5
    let page = 0, sortKey = null, sortDir = 1, q = ""
    const facet = new Set()
    const badgeClass = (s) => (s === "Success" ? "badge-secondary" : s === "Failed" ? "badge-error" : "badge-outline")
    const counts = {}; data.forEach((r) => { counts[r.status] = (counts[r.status] || 0) + 1 })
    const statuses = Object.keys(counts)
    const el = (tag, cls, text) => {
      const n = document.createElement(tag)
      if (cls) n.className = cls
      if (text != null) n.textContent = text
      return n
    }

    const setIcons = () => {
      root.querySelectorAll("th[data-dt-sort]").forEach((th) => {
        const active = th.dataset.dtSort === sortKey
        th.setAttribute("aria-sort", !active ? "none" : sortDir === 1 ? "ascending" : "descending")
        const ic = th.querySelector("[data-dt-sort-icon]")
        if (!ic) return
        const name = !active ? "hero-chevron-up-down" : sortDir === 1 ? "hero-arrow-up" : "hero-arrow-down"
        ic.className = name + " size-3.5 " + (active ? "opacity-100" : "opacity-50")
        ic.setAttribute("aria-hidden", "true")
      })
    }

    const render = () => {
      let rows = data.filter((r) => r.email.toLowerCase().includes(q) && (facet.size === 0 || facet.has(r.status)))
      if (sortKey) rows.sort((a, b) => (a[sortKey] > b[sortKey] ? 1 : a[sortKey] < b[sortKey] ? -1 : 0) * sortDir)
      const pages = Math.max(1, Math.ceil(rows.length / pageSize))
      page = Math.min(page, pages - 1)
      body.replaceChildren()
      rows.slice(page * pageSize, page * pageSize + pageSize).forEach((r) => {
        const tr = document.createElement("tr")
        const td1 = document.createElement("td")
        td1.appendChild(el("span", "badge " + badgeClass(r.status), r.status))
        tr.append(td1, el("td", "truncate", r.email), el("td", "dt-amount", "$" + r.amount.toFixed(2)))
        body.appendChild(tr)
      })
      info.textContent = rows.length + " row(s) · page " + (page + 1) + " of " + pages
      prev.disabled = page === 0
      next.disabled = page >= pages - 1
      setIcons()
    }

    const updateBadges = () => {
      facetBadges.replaceChildren()
      if (facet.size === 0) { facetBadges.className = "hidden"; return }
      facetBadges.className = "flex items-center gap-1"
      facetBadges.appendChild(el("span", "dt-facet-separator"))
      if (facet.size > 2) {
        facetBadges.appendChild(el("span", "badge badge-secondary", facet.size + " selected"))
      } else {
        facet.forEach((v) => facetBadges.appendChild(el("span", "badge badge-secondary", v)))
      }
    }
    const updateReset = () => { resetBtn.classList.toggle("hidden", q === "" && facet.size === 0) }
    const renderFacet = () => {
      facetList.replaceChildren()
      statuses.forEach((s) => {
        const li = document.createElement("li")
        const btn = el("button", "combo-item"); btn.type = "button"
        btn.append(
          el("span", "facet-check" + (facet.has(s) ? " is-on" : ""), facet.has(s) ? "✓" : ""),
          el("span", null, s),
          el("span", "ml-auto font-mono text-xs text-muted-foreground", counts[s])
        )
        btn.addEventListener("click", () => {
          if (facet.has(s)) facet.delete(s); else facet.add(s)
          page = 0; render(); renderFacet(); updateBadges(); updateReset()
        })
        li.appendChild(btn); facetList.appendChild(li)
      })
      facetClear.classList.toggle("hidden", facet.size === 0)
    }

    root.querySelectorAll("th[data-dt-sort]").forEach((th) => {
      th.setAttribute("tabindex", "0")
      th.setAttribute("aria-sort", "none")
      const sort = () => {
        const k = th.dataset.dtSort
        if (sortKey === k) sortDir = -sortDir
        else { sortKey = k; sortDir = 1 }
        render()
      }
      th.addEventListener("click", sort)
      th.addEventListener("keydown", (e) => {
        if (e.key === "Enter" || e.key === " ") { e.preventDefault(); sort() }
      })
    })
    filterEl.addEventListener("input", () => { q = filterEl.value.toLowerCase(); page = 0; render(); updateReset() })
    prev.addEventListener("click", () => { if (page > 0) { page--; render() } })
    next.addEventListener("click", () => { page++; render() })
    facetTrigger.addEventListener("click", () => facetPanel.classList.toggle("hidden"))
    document.addEventListener("click", (e) => { if (!e.composedPath().includes(facetWrap)) facetPanel.classList.add("hidden") })
    facetClearBtn.addEventListener("click", () => { facet.clear(); page = 0; render(); renderFacet(); updateBadges(); updateReset() })
    resetBtn.addEventListener("click", () => {
      facet.clear(); q = ""; filterEl.value = ""; page = 0
      render(); renderFacet(); updateBadges(); updateReset(); facetPanel.classList.add("hidden")
    })

    renderFacet(); render()
  }

  function initCarousel(carousel) {
    const wrap = carousel.parentElement
    carousel.setAttribute("role", "group")
    carousel.setAttribute("aria-roledescription", "carousel")
    if (!carousel.getAttribute("aria-label")) carousel.setAttribute("aria-label", "Carousel")
    const prev = wrap.querySelector("[data-carousel-prev]")
    const next = wrap.querySelector("[data-carousel-next]")
    if (next) {
      if (!next.getAttribute("aria-label")) next.setAttribute("aria-label", "Next slide")
      next.addEventListener("click", () => carousel.scrollBy({ left: carousel.clientWidth, behavior: "smooth" }))
    }
    if (prev) {
      if (!prev.getAttribute("aria-label")) prev.setAttribute("aria-label", "Previous slide")
      prev.addEventListener("click", () => carousel.scrollBy({ left: -carousel.clientWidth, behavior: "smooth" }))
    }
  }


// ---- Width-aware overflow: tab nav + chip row ------------------------------
// Both rows render every item twice: once in the row and once (hidden) in the
// overflow panel. Fitting only flips `hidden` on the two copies and never
// moves server-rendered nodes, so LiveView patches stay safe (the components
// mark those attributes with JS.ignore_attributes so a patch doesn't reset
// them, and the hooks re-fit in updated()). Measuring and applying run in one
// synchronous pass inside the ResizeObserver callback or updated(), before the
// browser paints, so the row never visibly jumps.

const outerW = (el) => el.getBoundingClientRect().width
function contentW(el) {
  const cs = getComputedStyle(el)
  return el.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight)
}
const rowGap = (el) => parseFloat(getComputedStyle(el).columnGap) || 0

// Which items stay in the row (indexes, ascending). Items keep their order
// while they fit; once some don't, the overflow control (moreW wide) takes
// their place. `pinned` (the active tab) always stays: it swaps out the last
// visible items until it fits. `moreAlways`: the overflow control shows anyway
// (it holds extra entries), so it always takes its space.
function fitRow({ widths, avail, gap, moreW, moreAlways, pinned }) {
  const span = (idx) => idx.reduce((s, i) => s + widths[i], 0) + gap * Math.max(0, idx.length - 1)
  const withMore = (idx) => span(idx) + (idx.length ? gap : 0) + moreW
  const fits = (w) => w <= avail + 0.5 // sub-pixel widths
  const all = widths.map((_, i) => i)
  if (fits(moreAlways ? withMore(all) : span(all))) return all
  const vis = []
  for (const i of all) {
    if (!fits(withMore([...vis, i]))) break
    vis.push(i)
  }
  if (pinned >= 0 && !vis.includes(pinned)) {
    while (vis.length && !fits(withMore([...vis, pinned]))) vis.pop()
    vis.push(pinned)
  }
  return vis
}

// Is any of `el` on screen: inside the window and every ancestor that clips it
// (a scrolling table body), and not under something else in its own layer (a
// sticky table header; a toast or a modal above it doesn't count)? A hit on
// one of its own ancestors counts as on screen: hit-testing skips an element
// with pointer-events: none, and daisyUI gives an open dropdown's trigger
// that, so the hit lands on the .dropdown around it.
function inView(el) {
  const r = el.getBoundingClientRect()
  let top = Math.max(r.top, 0)
  let bottom = Math.min(r.bottom, document.documentElement.clientHeight)
  let left = Math.max(r.left, 0)
  let right = Math.min(r.right, document.documentElement.clientWidth)
  for (let a = el.parentElement; a && a !== document.body; a = a.parentElement) {
    const cs = getComputedStyle(a)
    if (cs.overflowX === "visible" && cs.overflowY === "visible") continue
    const ar = a.getBoundingClientRect()
    top = Math.max(top, ar.top)
    bottom = Math.min(bottom, ar.bottom)
    left = Math.max(left, ar.left)
    right = Math.min(right, ar.right)
  }
  if (bottom <= top || right <= left) return false
  const hit = document.elementFromPoint((left + right) / 2, (top + bottom) / 2)
  const layer = (n) => n.closest("dialog[open], :popover-open")
  return !hit || el.contains(hit) || hit.contains(el) || layer(hit) !== layer(el)
}

// A picker's panel (select, combobox, date / range / time picker) floats in
// the browser's top layer (popover="manual", added here when the markup
// lacks it), so no ancestor clips it or scrolls to make room for it: a
// <dialog>'s box, a sheet's body, an overflow-hidden card. It stays where it
// is in the DOM, so the picker's own listeners (clicks, keys, focus, a click
// outside) work as before. Placed from the trigger's box on screen: below it,
// or above it when there's more room there, never past the window's edges
// (8px in), its height capped to the room it has. While open it follows the
// trigger as anything scrolls, the window resizes, the panel changes size or
// an animation (a dialog scaling in) ends, and `onLost` closes it once the trigger is out of view or its dialog
// closes. Esc with focus outside `root` (Safari doesn't focus a clicked
// button) still closes the panel - `onLost(true)` - and not the dialog
// around it; inside `root` the picker's own keys handle it (`escInside`:
// here too). `width: true` makes the panel as wide as the trigger; `end()`
// true lines up the ends instead of the starts. Browsers without the popover
// API keep the old in-flow (absolute) panel.
function floatPanel(root, panel, trigger, { onLost, width, end, escInside }) {
  let following = false
  let ro = null
  const isTop = (p) => typeof p.showPopover === "function"
  const place = () => {
    const p = panel()
    const t = trigger()
    if (!p || !t || !p.matches(":popover-open")) return
    const r = t.getBoundingClientRect()
    const vw = document.documentElement.clientWidth
    const vh = document.documentElement.clientHeight
    const gap = 4
    const edge = 8
    // layout width, not the box on screen: a dialog scales in as it opens
    if (width) p.style.width = Math.min(t.offsetWidth || r.width, vw - 2 * edge) + "px"
    p.style.maxHeight = ""
    const below = vh - edge - r.bottom - gap
    const above = r.top - gap - edge
    let h = p.offsetHeight
    const down = h <= below || below >= above
    const room = Math.max(0, down ? below : above)
    if (h > room) { p.style.maxHeight = room + "px"; h = p.offsetHeight }
    const w = p.offsetWidth
    const right = (getComputedStyle(t).direction === "rtl") !== !!(end && end())
    let x = right ? r.right - w : r.left
    if (x < edge || x + w > vw - edge) x = right ? r.left : r.right - w
    x = Math.max(edge, Math.min(x, vw - edge - w))
    p.style.left = x + "px"
    p.style.top = (down ? r.bottom + gap : r.top - gap - h) + "px"
    p.setAttribute("data-placement", down ? "bottom" : "top")
  }
  const lost = (focusBack) => { follow(false); onLost(focusBack) }
  const onMove = (e) => {
    const p = panel()
    const t = trigger()
    if (!p || !t || !p.matches(":popover-open")) return
    if (e.type === "scroll" && e.target instanceof Node && p.contains(e.target)) return
    if (inView(t)) place()
    else lost(p.contains(document.activeElement))
  }
  const onKey = (e) => {
    if (e.key !== "Escape" || e.defaultPrevented) return
    const a = document.activeElement
    if (!escInside && a && a !== document.body && root.contains(a)) return
    e.preventDefault(); e.stopPropagation()
    lost(true)
  }
  // a <dialog> closing with the panel open inside it (close doesn't bubble)
  const onClose = (e) => {
    const p = panel()
    if (p && e.target instanceof Node && e.target !== p && e.target.contains(p)) lost(false)
  }
  const follow = (on) => {
    if (on === following) return
    following = on
    const m = on ? "addEventListener" : "removeEventListener"
    window[m]("scroll", onMove, { capture: true, passive: true })
    window[m]("resize", onMove)
    // a dialog's (or sheet's) open animation moves the trigger without a scroll
    document[m]("animationend", onMove, true)
    document[m]("transitionend", onMove, true)
    document[m]("close", onClose, true)
    document[m]("keydown", onKey, true)
    if (ro) { ro.disconnect(); ro = null }
    const p = panel()
    if (on && p && typeof ResizeObserver === "function") {
      ro = new ResizeObserver(() => place())
      ro.observe(p)
    }
  }
  // after the caller has shown or hidden the panel's content
  const sync = (open) => {
    const p = panel()
    if (!p || !isTop(p)) return
    if (!p.hasAttribute("popover")) p.setAttribute("popover", "manual")
    const showing = p.matches(":popover-open")
    try {
      if (open && !showing && p.isConnected) p.showPopover()
      if (!open && showing) p.hidePopover()
    } catch (_) { /* a detached panel: nothing to show */ }
    follow(open && p.matches(":popover-open"))
    if (open) place()
  }
  return { sync, place }
}

// A trigger + panel inside `root` (the More menu, the +N popover). Listeners
// are delegated and nodes are looked up on use, so a patch that replaces them
// keeps working; sync() re-applies the open state after a patch. A panel with
// the popover attribute (popover="manual") opens in the browser's top layer,
// so no ancestor clips it - a table cell, a scrolling card. It stays where it
// is in the DOM (clicks and focus work as before) and is placed from the
// trigger's box on screen: under it, or above it when the window has more
// room there. While it's open it follows the trigger as anything scrolls or
// the window resizes, and it closes once the trigger is out of view. The
// panel is focusable (tabindex="-1"): pressing on its text or padding focuses
// it, not a focusable ancestor (a data table row), which would close it.
function disclosure(root, sel, { flipTo, horizontal, pick }) {
  let isOpen = false
  let following = false
  const align = flipTo === "start" ? "end" : "start" // where it opens unflipped
  const get = (s) => root.querySelector(s)
  // the trigger + panel's container (sel.wrap, or the root itself)
  const wrapOf = () => (sel.wrap ? get(sel.wrap) : root)
  const items = () => [...root.querySelectorAll(sel.item)].filter((el) => el.offsetParent !== null)
  const topLayer = (p) => p.hasAttribute("popover") && typeof p.showPopover === "function"
  // top layer: fixed at the trigger's container - its start (data-align="end":
  // its end) edge on the panel's, below it or (no room) above it, the CSS
  // margin apart
  const anchor = (p, w) => {
    const end = (p.getAttribute("data-align") || align) === "end"
    const cs = getComputedStyle(p)
    const size = p.getBoundingClientRect()
    p.style.left = (end !== (cs.direction === "rtl") ? w.right - size.width : w.left) + "px"
    const vh = document.documentElement.clientHeight
    const gap = parseFloat(cs.marginTop) || 0
    const above = w.bottom + gap + size.height > vh - 8 && w.top > vh - w.bottom
    p.style.top = above ? "auto" : w.bottom + "px"
    p.style.bottom = above ? vh - w.top + "px" : "auto"
  }
  const place = (p) => {
    // keep the panel on screen: flip its alignment when it would overflow, and
    // shift it back in when it's too wide for either (a phone)
    p.removeAttribute("data-align")
    p.style.translate = ""
    const w = topLayer(p) && (wrapOf() || root).getBoundingClientRect()
    if (w) anchor(p, w)
    const vw = document.documentElement.clientWidth
    let r = p.getBoundingClientRect()
    if (r.left < 8 || r.right > vw - 8) {
      p.setAttribute("data-align", flipTo)
      if (w) anchor(p, w)
    }
    r = p.getBoundingClientRect()
    const shift = r.left < 8 ? 8 - r.left : r.right > vw - 8 ? vw - 8 - r.right : 0
    if (shift) p.style.translate = shift + "px 0"
  }
  // scrolling (the page or any scroll region; capture sees them all) and
  // resizing move the trigger: the panel goes with it, or closes when the
  // trigger is gone from view (focus in the panel goes back to the trigger)
  const onMove = (e) => {
    const t = get(sel.trigger)
    const p = get(sel.panel)
    if (!isOpen || !t || !p || (e.type === "scroll" && e.target instanceof Node && p.contains(e.target))) return
    if (inView(t)) { place(p); return }
    const back = p.contains(document.activeElement)
    set(false)
    if (back) t.focus({ preventScroll: true })
  }
  const follow = (on) => {
    if (on === following) return
    following = on
    const method = on ? "addEventListener" : "removeEventListener"
    window[method]("scroll", onMove, { capture: true, passive: true })
    window[method]("resize", onMove)
  }
  const sync = () => {
    const t = get(sel.trigger)
    const p = get(sel.panel)
    if (!t || !p) { follow(false); return }
    t.setAttribute("aria-expanded", String(isOpen))
    p.hidden = !isOpen
    const top = topLayer(p)
    if (top && p.matches(":popover-open") !== isOpen) isOpen ? p.showPopover() : p.hidePopover()
    follow(isOpen && top)
    if (isOpen) place(p)
  }
  const set = (open, focus) => {
    isOpen = open
    sync()
    if (!open || !focus) return
    const list = items()
    const el = focus === "last" ? list[list.length - 1] : list[0]
    if (el) el.focus()
  }
  // e.detail === 0: keyboard activation (Enter / Space) - move into the panel.
  // Choosing a `pick` entry (a menu link; patch links don't reload) closes it.
  root.addEventListener("click", (e) => {
    if (e.target.closest(sel.trigger)) set(!isOpen, e.detail === 0 && "first")
    else if (isOpen && pick && e.target.closest(sel.panel) && e.target.closest(pick)) {
      set(false)
      if (e.detail === 0) { const t = get(sel.trigger); if (t) t.focus() }
    }
  })
  root.addEventListener("keydown", (e) => {
    if (e.target.closest(sel.trigger)) {
      if (e.key === "ArrowDown") { e.preventDefault(); set(true, "first") }
      else if (e.key === "ArrowUp") { e.preventDefault(); set(true, "last") }
      else if (e.key === "Escape" && isOpen) { e.preventDefault(); e.stopPropagation(); set(false) }
      return
    }
    if (!isOpen || !e.target.closest(sel.panel)) return
    const list = items()
    const i = list.indexOf(document.activeElement)
    const go = (j) => { e.preventDefault(); if (list.length) list[(j + list.length) % list.length].focus() }
    if (e.key === "ArrowDown" || (horizontal && e.key === "ArrowRight")) go(i + 1)
    else if (e.key === "ArrowUp" || (horizontal && e.key === "ArrowLeft")) go(i < 0 ? list.length - 1 : i - 1)
    else if (e.key === "Home") go(0)
    else if (e.key === "End") go(list.length - 1)
    else if (e.key === "Escape") {
      // stopPropagation: don't also close a surrounding sheet / dialog
      e.preventDefault(); e.stopPropagation(); set(false)
      const t = get(sel.trigger)
      if (t) t.focus()
    }
  })
  root.addEventListener("focusout", (e) => {
    const wrap = wrapOf()
    if (isOpen && e.relatedTarget && !(wrap && wrap.contains(e.relatedTarget))) set(false)
  })
  // composedPath: a click that removes its own target (a chip's ×) still counts as inside
  document.addEventListener("click", (e) => {
    const wrap = wrapOf()
    if (isOpen && !(wrap && e.composedPath().includes(wrap))) set(false)
  })
  return { sync, set, isOpen: () => isOpen }
}

// <.tab_nav>: link tabs; the ones that don't fit move into the More menu.
function initTabNav(root) {
  if (root.__sdTabNav) return root.__sdTabNav
  const q = (s) => root.querySelector(s)
  const qa = (s) => [...root.querySelectorAll(s)]
  const menu = disclosure(root, {
    wrap: "[data-tab-nav-more]",
    trigger: "[data-tab-nav-trigger]",
    panel: "[data-tab-nav-menu]",
    item: "[data-tab-nav-menu] a",
  }, { flipTo: "start", pick: "a" })

  // a list's views on phones lie on the table's column names: a name under the
  // button is marked, and the CSS hides it
  function cover(fold) {
    const bar = root.closest(".table-toolbar")
    const table = bar && bar.parentElement.querySelector(":scope > .table-toolbar ~ .data-table")
    if (!table) return
    const b = q(".tab-nav-list").getBoundingClientRect()
    table.querySelectorAll("thead th").forEach((th) => {
      const r = th.firstElementChild && th.firstElementChild.getBoundingClientRect()
      const on = fold && !!r && r.width > 0 && r.left < b.right + 8 && r.right > b.left && r.top < b.bottom && r.bottom > b.top
      if (th.hasAttribute("data-covered") !== on) th.toggleAttribute("data-covered", on)
    })
  }

  function fit() {
    const list = q(".tab-nav-list")
    const tabsEl = q("[data-tab-nav-tabs]")
    const more = q("[data-tab-nav-more]")
    if (!list || !tabsEl || !more || !root.offsetWidth) return
    const items = qa("[data-tab-nav-item]")
    const extras = !!q("[data-tab-nav-entry]")
    const focused = document.activeElement
    // measure everything at its natural width (same task, nothing paints)
    root.removeAttribute("data-squeezed")
    root.removeAttribute("data-collapsed")
    items.forEach((el) => { el.hidden = false })
    more.hidden = false
    const cs = getComputedStyle(list)
    const chrome = parseFloat(cs.paddingLeft) + parseFloat(cs.paddingRight) +
      parseFloat(cs.borderLeftWidth) + parseFloat(cs.borderRightWidth)
    const avail = contentW(root) - chrome
    const gap = rowGap(tabsEl)
    const widths = items.map(outerW)
    const moreW = outerW(more)
    const pinned = items.findIndex((el) => el.classList.contains("tab-active"))
    let vis = fitRow({ widths, avail, gap, moreW, moreAlways: extras, pinned })
    // the active tab and More don't fit side by side: fold every tab into the
    // menu, and the trigger names the active tab (CSS swaps its label)
    const needsMore = extras || items.length > 1
    // --tab-nav-fold: 1 (a list's views on phones): always the one button
    const fold = getComputedStyle(root).getPropertyValue("--tab-nav-fold").trim() === "1"
    const collapsed = pinned >= 0 && needsMore && (fold || widths[pinned] + gap + moreW > avail + 0.5)
    if (collapsed) vis = []
    const shown = new Set(vis)
    // apply
    items.forEach((el, i) => { el.hidden = !shown.has(i) })
    qa("[data-tab-nav-copy]").forEach((el) => { el.hidden = shown.has(Number(el.dataset.index)) })
    const overflowed = vis.length < items.length
    const ov = q("[data-tab-nav-overflow]")
    if (ov) ov.hidden = !overflowed
    const sep = q("[data-tab-nav-sep]")
    if (sep) sep.hidden = !(overflowed && extras)
    more.hidden = !(overflowed || extras)
    const used = vis.reduce((s, i) => s + widths[i], 0) + gap * Math.max(0, vis.length - 1) +
      (more.hidden ? 0 : moreW + (vis.length ? gap : 0))
    root.toggleAttribute("data-collapsed", collapsed)
    root.toggleAttribute("data-squeezed", !collapsed && used > avail + 0.5)
    root.setAttribute("data-ready", "")
    if (more.hidden && menu.isOpen()) menu.set(false)
    menu.sync()
    if (root.classList.contains("table-toolbar-views")) cover(fold)
    // a focused tab that just moved into the menu hands focus to More
    if (focused && focused.matches("[data-tab-nav-item]") && focused.hidden && !more.hidden) {
      q("[data-tab-nav-trigger]").focus()
    }
  }

  // arrows across the visible tabs and the More trigger (Tab works as usual)
  root.addEventListener("keydown", (e) => {
    const cur = e.target.closest("[data-tab-nav-item], [data-tab-nav-trigger]")
    if (!cur || !["ArrowLeft", "ArrowRight", "Home", "End"].includes(e.key)) return
    const stops = qa("[data-tab-nav-item], [data-tab-nav-trigger]").filter((el) => !el.closest("[hidden]"))
    const rtl = getComputedStyle(root).direction === "rtl"
    const i = stops.indexOf(cur)
    const step = (e.key === "ArrowRight") !== rtl ? 1 : -1
    const j = e.key === "Home" ? 0 : e.key === "End" ? stops.length - 1 : (i + step + stops.length) % stops.length
    e.preventDefault()
    stops[j].focus()
  })

  const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(() => fit()) : null
  if (ro) ro.observe(root)
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(fit)
  fit()
  const api = { refresh: fit, destroy() { if (ro) ro.disconnect(); menu.set(false) } }
  root.__sdTabNav = api
  return api
}

// <.chip_row> motion - the micro tier, transform and opacity only (WAAPI, so
// it needs no inline styles in markup and stays CSP-safe). A chip added after
// mount scales and fades in (0.9 -> 1, CHIP_MS ease-out); a removed one leaves
// the flow at once (absolute, where it stood) and scales and fades out while
// the chips after it slide into its place (FLIP on `translate`). Removed nodes
// stay CHIP_HOLD - the length of a <.reveal> collapse - with the row holding
// its height, so a reveal that closes in the same patch shrinks around the
// fading chip. LiveView keeps them through their phx-remove transition (the
// component renders it); in dead views the hook does. The +N count is frozen
// until the exits end. Reduced motion: no scale, no slide, instant.
const CHIP_MS = 150
const CHIP_HOLD = 180
const reducedMotion = () =>
  typeof matchMedia === "function" && matchMedia("(prefers-reduced-motion: reduce)").matches
const canAnimate = () => typeof Element.prototype.animate === "function" && !reducedMotion()
// layout width, ignoring a running scale animation
function layoutW(el) {
  const w = outerW(el)
  const s = parseFloat(getComputedStyle(el).scale)
  return s > 0 ? w / s : w
}

// A stacked chip's values leaving and rejoining it: 180ms, opacity and transform.
// Hover opens after a short pause, so a pointer crossing the row doesn't make it
// ripple, and closes 150ms after the pointer leaves. Only one stack is open on
// the page (openChipRow holds its row).
const STACK_MS = 180
const STACK_OPEN_DELAY = 120
const STACK_CLOSE_DELAY = 150
let openChipRow = null

// <.chip_row>: removable chips; the ones that don't fit collapse into "+N". A
// chip with several values is a stack: its values open inline in the row on
// hover, keyboard focus or a tap, and the chips after it slide over to make room.
function initChipRow(root) {
  if (root.__sdChipRow) return root.__sdChipRow
  const q = (s) => root.querySelector(s)
  const qa = (s) => [...root.querySelectorAll(s)]
  const pop = disclosure(root, {
    wrap: "[data-chip-row-more]",
    trigger: "[data-chip-row-trigger]",
    panel: "[data-chip-row-panel]",
    item: "[data-chip-row-panel] [data-chip-copy]:not([data-chip-exiting]) [data-chip-remove]",
  }, { flipTo: "end", horizontal: true })
  // where focus goes after a removal: { copy, pos } (position among the visible chips)
  let refocus = null

  const MOVERS = "[data-chip], [data-chip-copy], [data-chip-value], [data-chip-row-more], [data-chip-row-actions]"
  const known = new WeakSet() // nodes already rendered (no enter animation)
  const pos = new WeakMap() // node -> { x, y, shown }: its layout box at the last sync
  const slides = new WeakMap() // node -> its running FLIP animation
  const exiting = new Map() // node -> true when the hook removes it (dead views)
  const lvLeaving = new Map() // node -> LiveView removals pending (phx-remove runs)
  const skips = new WeakMap() // node that came back -> LiveView removals it ignores
  let holdTimer = null
  let scheduled = false
  let ready = false
  let foldedValues = new Set() // an open stack's values that went into +N

  const setCount = (trigger, n) => {
    trigger.setAttribute("data-count", "+" + n)
    trigger.setAttribute("aria-label", (trigger.dataset.moreLabel || "Show {count} more").replace("{count}", n))
  }
  const leaving = (el) => el.hasAttribute("data-chip-exiting")
  const live = (sel) => qa(sel).filter((el) => !leaving(el))
  const visible = (sel) => live(sel).filter((el) => !el.closest("[hidden]"))

  // With a stack open its values take the room first: the chips after it fold
  // into +N as needed, and only then, when the values alone are too wide, the
  // last values follow them (flat in +N). The chips before it never move.
  function fit() {
    const more = q("[data-chip-row-more]")
    const trigger = q("[data-chip-row-trigger]")
    if (!more || !trigger || !root.offsetWidth) return
    const chips = live("[data-chip]")
    const actions = live("[data-chip-row-actions]")[0]
    const openLi = stackId ? chips.find((el) => el.id === stackId) : null
    const values = openLi ? stackValues(openLi) : []
    const list = openLi && openLi.querySelector("[data-chip-stack-list]")
    root.removeAttribute("data-squeezed")
    chips.forEach((el) => { el.hidden = false })
    if (list) list.hidden = false
    values.forEach((el) => { el.hidden = false })
    more.hidden = false
    setCount(trigger, chips.length + values.length) // the widest label this row can need
    const gap = rowGap(root)
    const avail = contentW(root) - (actions ? layoutW(actions) + gap : 0)
    const widths = chips.map(layoutW)
    const moreW = outerW(more)
    let vis = fitRow({ widths, avail, gap, moreW, moreAlways: false, pinned: -1 })
    let folded = []
    const open = chips.indexOf(openLi)
    if (open >= 0 && !vis.includes(open)) {
      // keep what's before the stack; as many values as fit beside +N
      const before = open ? widths.slice(0, open).reduce((sum, w) => sum + w + gap, 0) : 0
      const valueWs = values.map(layoutW)
      const stackW = (k) => widths[open] - valueWs.slice(k).reduce((sum, w) => sum + w + gap, 0)
      let k = values.length
      while (k > 0 && before + stackW(k) + gap + moreW > avail + 0.5) k--
      if (before + stackW(0) + gap + moreW > avail + 0.5) {
        // the stack itself no longer fits: it goes into +N, closed
        closeStack(false, false)
        fit()
        return
      }
      vis = [...Array(open + 1).keys()]
      widths[open] = stackW(k)
      folded = values.slice(k)
      folded.forEach((el) => { el.hidden = true })
      if (k === 0) list.hidden = true
    }
    const shown = new Set(vis)
    chips.forEach((el, i) => { el.hidden = !shown.has(i) })
    foldedValues = new Set(folded.map((el) => el.dataset.value))
    showCopies()
    const rest = chips.length - vis.length + folded.length
    setCount(trigger, rest)
    more.hidden = rest === 0
    const used = vis.reduce((s, i) => s + widths[i], 0) + gap * Math.max(0, vis.length - 1) +
      (rest ? moreW + (vis.length ? gap : 0) : 0)
    root.toggleAttribute("data-squeezed", used > avail + 0.5)
    root.setAttribute("data-ready", "")
    if (more.hidden && pop.isOpen()) pop.set(false)
    pop.sync()
  }

  // +N lists the chips the row hid, and an open stack's values that didn't fit.
  function showCopies() {
    const inRow = new Set(live("[data-chip]").filter((el) => !el.hidden).map((el) => el.dataset.index))
    const li = stackId && document.getElementById(stackId)
    const openIndex = li && li.dataset.index
    live("[data-chip-copy]").forEach((el) => {
      el.hidden = el.dataset.index === openIndex ? !foldedValues.has(el.dataset.value) : inRow.has(el.dataset.index)
    })
  }

  // A chip's own × (a stack's values have theirs in its list).
  const chipBtn = (el) =>
    [...el.querySelectorAll("[data-chip-remove]")].find((b) => !b.closest("[data-chip-stack-list]"))

  // After a removal, focus the chip that took the removed one's place (or the
  // one before it), else +N, else the last chip, else the first action. A
  // value removed from an open stack: the next ×, or, with one value left, that
  // chip's ×.
  function restoreFocus() {
    if (!refocus) return
    const a = document.activeElement
    if (a && a !== document.body && root.contains(a) && !a.closest("[data-chip-exiting]")) { refocus = null; return }
    const { copy, pos: at, stack: fromStack, pointer } = refocus
    refocus = null
    const pick = (list) => list[Math.min(at, list.length - 1)]
    // focus moved after a click isn't keyboard focus: it opens no other stack
    const move = (el) => {
      quiet = pointer
      el.focus()
      quiet = false
    }
    const stack = fromStack && document.getElementById(fromStack)
    if (stack && !leaving(stack) && !stack.closest("[hidden]")) {
      const btns = stackValues(stack).filter((el) => !el.hidden).map((el) => el.querySelector("[data-chip-remove]")).filter(Boolean)
      const target = pick(btns) || chipBtn(stack) || stack.querySelector("[data-chip-stack-open]")
      if (target) { move(target); return }
    }
    const rowBtns = visible("[data-chip]").map(chipBtn).filter(Boolean)
    const copyBtns = pop.isOpen()
      ? visible("[data-chip-copy]").map(chipBtn).filter(Boolean)
      : []
    const trigger = q("[data-chip-row-trigger]")
    const actions = live("[data-chip-row-actions]")[0]
    const target = (copy ? pick(copyBtns) : pick(rowBtns)) ||
      (trigger && !trigger.closest("[hidden]") && trigger) ||
      rowBtns[rowBtns.length - 1] ||
      (actions && actions.querySelector("button, a[href], input, select"))
    if (target) move(target)
  }

  // Remember where every chip, +N and the actions sit (offset box: layout,
  // not the animated position) - the "first" of FLIP for the next change.
  function measure() {
    qa(MOVERS).forEach((el) => {
      if (leaving(el)) return
      known.add(el)
      pos.set(el, { x: el.offsetLeft, y: el.offsetTop, shown: !el.closest("[hidden]") })
    })
  }

  function slide(el, from) {
    let dx = from.x - el.offsetLeft
    let dy = from.y - el.offsetTop
    if (!dx && !dy) return
    const running = slides.get(el)
    if (running) {
      // start from where it is now, mid-slide
      const [tx = 0, ty = 0] = (getComputedStyle(el).translate.match(/-?[\d.]+/g) || []).map(Number)
      dx += tx
      dy += ty
      running.cancel()
    }
    const a = el.animate([{ translate: `${dx}px ${dy}px` }, { translate: "0px 0px" }], { duration: CHIP_MS, easing: "ease-out" })
    slides.set(el, a)
    a.onfinish = () => { if (slides.get(el) === a) slides.delete(el) }
  }

  const enter = (el) =>
    el.animate([{ scale: 0.9, opacity: 0 }, { scale: 1, opacity: 1 }], { duration: CHIP_MS, easing: "ease-out" })

  // A chip, chip copy or the actions leaving. `own`: the hook removes the node
  // (dead views); otherwise LiveView does, after its phx-remove transition,
  // unless a patch renders it again first (returned()).
  function exit(el, own) {
    if (leaving(el)) return
    if (el.id && el.id === stackId) closeStack(false, false)
    el.setAttribute("data-chip-exiting", "")
    el.inert = true // out of the tab order and the a11y tree right away
    if (el.closest("[hidden]") || !canAnimate()) {
      el.hidden = true
      if (own) el.remove()
      return
    }
    exiting.set(el, own)
    hold()
    const from = pos.get(el)
    const at = from && from.shown ? from : { x: el.offsetLeft, y: el.offsetTop }
    const cs = getComputedStyle(el)
    const start = {
      scale: cs.scale === "none" ? "1" : cs.scale,
      opacity: cs.opacity,
      translate: cs.translate === "none" ? "0px 0px" : cs.translate,
    }
    const w = layoutW(el)
    el.getAnimations().forEach((a) => a.cancel())
    slides.delete(el)
    Object.assign(el.style, { position: "absolute", left: at.x + "px", top: at.y + "px", width: w + "px", margin: "0" })
    el.animate([start, { scale: 0.9, opacity: 0, translate: start.translate }], {
      duration: CHIP_MS,
      easing: "ease-out",
      fill: "forwards",
    })
  }

  // Keep the row's height while chips fade out of the flow; release it (and
  // re-fit, so +N recounts) once the last exit is over.
  function hold() {
    if (!holdTimer) {
      const ul = q("[data-chip-row-chips]")
      for (const el of [root, ul]) if (el) el.style.minHeight = getComputedStyle(el).height
    }
    clearTimeout(holdTimer)
    holdTimer = setTimeout(release, CHIP_HOLD)
  }
  function release() {
    holdTimer = null
    returned()
    exiting.forEach((own, el) => {
      el.hidden = true
      if (own) el.remove()
    })
    exiting.clear()
    const ul = q("[data-chip-row-chips]")
    for (const el of [root, ul]) if (el) el.style.minHeight = ""
    sync(true)
  }

  // A node LiveView is removing (its phx-remove ran) that a later patch
  // rendered again - a chip with the same value back mid-exit. That patch's
  // morph took data-chip-exiting away. LiveView (1.1, 1.2) still removes a
  // phx-remove node once its transition ends, so the node lets those removals
  // pass it by, and its exit is undone from where it stands.
  function returned() {
    lvLeaving.forEach((removals, el) => {
      if (!el.isConnected) lvLeaving.delete(el)
      else if (!leaving(el)) { lvLeaving.delete(el); revive(el, removals) }
    })
  }
  function revive(el, removals) {
    exiting.delete(el)
    const cs = getComputedStyle(el)
    const from = { scale: cs.scale === "none" ? "1" : cs.scale, opacity: cs.opacity }
    el.getAnimations().forEach((a) => a.cancel())
    Object.assign(el.style, { position: "", left: "", top: "", width: "", margin: "" })
    el.inert = false
    // fit() and showCopies() say where chips and copies show; a value and the
    // actions just show again
    if (!el.matches("[data-chip], [data-chip-copy]")) el.hidden = false
    if (canAnimate() && Number(from.opacity) < 1) {
      el.animate([from, { scale: 1, opacity: 1 }], { duration: CHIP_MS, easing: "ease-out" })
    }
    // LiveView's pending removals call el.remove(): it ignores that many, then
    // removes as usual
    skips.set(el, (skips.get(el) || 0) + removals)
    el.remove = () => {
      const left = skips.get(el) - 1
      if (left > 0) skips.set(el, left)
      else { skips.delete(el); delete el.remove }
    }
  }

  // Apply a change: re-fit (unless chips are still fading out), then animate
  // what moved or arrived since the last measure.
  function sync(animate) {
    scheduled = false
    returned()
    syncStack()
    // while chips fade out the row isn't re-fit, but a new copy (a stack that
    // just became a normal chip) still shows if its chip is in +N
    if (!exiting.size) fit()
    else showCopies()
    restoreFocus()
    if (animate && ready && canAnimate()) {
      qa(MOVERS).forEach((el) => {
        if (leaving(el) || el.closest("[hidden]")) return
        const from = pos.get(el)
        // new nodes, and chips the re-fit pulled out of +N, fade in
        if (!known.has(el) || (from && !from.shown && el.hasAttribute("data-chip"))) enter(el)
        else if (from && from.shown) slide(el, from)
      })
    }
    measure()
  }
  const schedule = () => {
    if (scheduled) return
    scheduled = true
    queueMicrotask(() => { if (scheduled) sync(true) })
  }

  // ---- Stacks: the open one, and why it is open ------------------------------
  // It stays open while any reason holds: the pointer is on the stack or its
  // values, keyboard focus is in them, or a tap opened it. The attributes it sets
  // are kept across patches (keep_client_attrs); syncStack() re-applies them and
  // follows the server: a stack that is gone or is now a normal chip is closed.
  let stackId = null
  let via = { hover: false, focus: false, tap: false }
  // Esc closed it: it stays closed until the pointer and focus have left
  let dismissed = null
  // the chips just moved (it opened, or a value left) with the pointer at rest:
  // what's under it changed, so only a real pointer move can say it left
  let stuck = false
  let stackTimer = null
  let openTimer = null
  let lastPointer = "mouse"
  let quiet = false // moving focus ourselves: this focus opens nothing
  // the chips moved: another stack may have slid under a pointer that stayed
  // put. It opens only once the pointer really moves.
  let settled = true
  let poppedOpen = false // the stack opened +N because no value fit in the row
  const stackAnims = new WeakMap()

  const STACK = "[data-chip-stack]"
  const stackEl = () => (stackId && document.getElementById(stackId)) || null
  const stackOf = (target) => (target instanceof Element ? target.closest(STACK) : null)
  // +N holds the open stack's values that didn't fit: going there isn't leaving
  const holdsValues = (target) =>
    foldedValues.size > 0 && target instanceof Element && !!target.closest("[data-chip-row-more]")
  const canHover = () => typeof matchMedia !== "function" || matchMedia("(hover: hover)").matches
  const stackValues = (li) => [...li.querySelectorAll("[data-chip-value]")].filter((el) => !leaving(el))

  // Each value travels between the stack's face and its place in the row.
  // Transform and opacity only.
  function unstack(li, closing) {
    const from = li.querySelector("[data-chip-stack-front]").getBoundingClientRect()
    const timing = { duration: STACK_MS, easing: "ease-out", fill: closing ? "forwards" : "none" }
    return stackValues(li).filter((el) => !el.closest("[hidden]")).map((chip) => {
      const r = chip.getBoundingClientRect()
      const stacked = { translate: `${from.left - r.left}px ${from.top - r.top}px`, scale: 0.9, opacity: 0 }
      const frames = [stacked, { translate: "0px 0px", scale: 1, opacity: 1 }]
      return chip.animate(closing ? frames.reverse() : frames, timing)
    })
  }

  function cancelClosing(list) {
    const running = stackAnims.get(list)
    if (running) { running.forEach((a) => a.cancel()); stackAnims.delete(list) }
    list.style.position = ""
    list.style.left = ""
    list.style.top = ""
    list.inert = false
  }

  function showStack(li) {
    const list = li.querySelector("[data-chip-stack-list]")
    cancelClosing(list)
    li.querySelector("[data-chip-stack-open]").setAttribute("aria-expanded", "true")
    list.hidden = false
  }

  // The values leave the flow where they stand and travel back while the chips
  // after them slide home.
  function hideValues(li, list) {
    const done = () => {
      cancelClosing(list)
      list.hidden = true
    }
    if (list.hidden || !canAnimate() || leaving(li)) { done(); return }
    const [x, y] = [list.offsetLeft, list.offsetTop]
    list.inert = true
    Object.assign(list.style, { position: "absolute", left: x + "px", top: y + "px" })
    const anims = unstack(li, true)
    if (!anims.length) { done(); return }
    stackAnims.set(list, anims)
    anims[0].onfinish = () => { if (stackAnims.get(list) === anims) done() }
  }

  function openStack(li, why) {
    clearTimeout(stackTimer)
    clearTimeout(openTimer)
    if (stackId !== li.id) {
      measure()
      closeStack(false, false)
      if (openChipRow && openChipRow !== api) openChipRow.closeStack()
      if (pop.isOpen()) pop.set(false)
      stackId = li.id
      openChipRow = api
      listen(true)
      showStack(li)
      if (why === "hover") { stuck = true; unsettle() }
      sync(true)
      if (stackId === li.id && canAnimate()) unstack(li, false)
      // no room for any value in the row: they are all in +N, so show it. After
      // this event, whose click would count as outside the popover.
      setTimeout(() => {
        const list = stackId === li.id && li.querySelector("[data-chip-stack-list]")
        if (list && list.hidden && !pop.isOpen()) { pop.set(true); poppedOpen = true }
      })
    }
    via[why] = true
  }

  // `focus`: put focus on the stack (Esc). Values about to hide never keep it.
  // `resync` false: the caller re-fits the row.
  function closeStack(focus, resync = true) {
    clearTimeout(stackTimer)
    clearTimeout(openTimer)
    if (!stackId) return
    if (resync) measure()
    const li = stackEl()
    stackId = null
    foldedValues = new Set()
    via = { hover: false, focus: false, tap: false }
    stuck = false
    listen(false)
    if (openChipRow === api) openChipRow = null
    if (poppedOpen) {
      poppedOpen = false
      if (pop.isOpen()) pop.set(false)
    }
    if (li) {
      const opener = li.querySelector("[data-chip-stack-open]")
      const list = li.querySelector("[data-chip-stack-list]")
      if (opener) opener.setAttribute("aria-expanded", "false")
      if (opener && (focus || (list && list.contains(document.activeElement)))) {
        quiet = true
        opener.focus({ preventScroll: true })
        quiet = false
      }
      if (list) hideValues(li, list)
    }
    if (resync) {
      unsettle()
      sync(true)
    }
  }

  const closeSoon = () => {
    clearTimeout(stackTimer)
    stackTimer = setTimeout(() => {
      if (!via.hover && !via.focus && !via.tap) closeStack()
    }, STACK_CLOSE_DELAY)
  }

  // What the patch left: closed if the stack went away or is a normal chip now,
  // otherwise still showing.
  function syncStack() {
    if (!stackId) return
    const li = stackEl()
    if (!li || !li.isConnected || !li.matches(STACK) || leaving(li)) { closeStack(false, false); return }
    showStack(li)
  }

  // Only while one is open: outside clicks, Esc wherever focus is, the window
  // losing focus, the pointer moving.
  const onOutside = (e) => {
    const li = stackEl()
    const more = q("[data-chip-row-more]")
    if (li && !e.composedPath().includes(li) && !(foldedValues.size && e.composedPath().includes(more))) closeStack()
  }
  const onEsc = (e) => {
    if (e.key !== "Escape") return
    const li = stackEl()
    if (!li) return
    // stopPropagation: don't also close a surrounding sheet / dialog, or go back
    e.preventDefault()
    e.stopPropagation()
    const a = document.activeElement
    dismissed = li.id
    closeStack(!a || a === document.body || li.contains(a))
  }
  const onWindowBlur = () => {
    via.focus = false
    if (!via.hover && !via.tap) closeStack()
  }
  const onPointerMove = (e) => {
    if (!stuck || e.pointerType === "touch") return
    stuck = false
    const li = stackEl()
    if (li && !(e.target instanceof Node && li.contains(e.target)) && !holdsValues(e.target)) { via.hover = false; closeSoon() }
  }
  function listen(on) {
    const method = on ? "addEventListener" : "removeEventListener"
    document[method]("click", onOutside)
    document[method]("keydown", onEsc, true)
    document[method]("pointermove", onPointerMove)
    window[method]("blur", onWindowBlur)
  }

  const hoverOpen = (e) => {
    if (e.pointerType === "touch" || !canHover()) return
    const li = stackOf(e.target)
    if (!li || !root.contains(li) || leaving(li) || li.closest("[hidden]") || dismissed === li.id) return
    if (stackId === li.id) { openStack(li, "hover"); return }
    clearTimeout(openTimer)
    openTimer = setTimeout(() => {
      if (li.isConnected && !leaving(li) && dismissed !== li.id && li.matches(STACK)) openStack(li, "hover")
    }, STACK_OPEN_DELAY)
  }
  const onSettle = (e) => {
    settled = true
    hoverOpen(e)
  }
  function unsettle() {
    if (!settled) return
    settled = false
    document.addEventListener("pointermove", onSettle, { once: true })
  }

  root.addEventListener("pointerdown", (e) => { lastPointer = e.pointerType || "mouse" })
  root.addEventListener("pointerover", (e) => {
    if (stackId && e.pointerType !== "touch" && holdsValues(e.target)) {
      clearTimeout(stackTimer)
      via.hover = true
      return
    }
    if (settled) hoverOpen(e)
  })
  root.addEventListener("pointerout", (e) => {
    if (e.pointerType === "touch") return
    if (stackId && holdsValues(e.target) && !holdsValues(e.relatedTarget)) {
      const open = stackEl()
      if (open && e.relatedTarget instanceof Node && open.contains(e.relatedTarget)) return
      via.hover = false
      if (!via.focus && !via.tap) closeSoon()
      return
    }
    const li = stackOf(e.target)
    if (!li || (e.relatedTarget instanceof Node && li.contains(e.relatedTarget))) return
    clearTimeout(openTimer)
    if (dismissed === li.id) dismissed = null
    if (li.id !== stackId || stuck) return
    via.hover = false
    if (!via.focus && !via.tap) closeSoon()
  })
  root.addEventListener("focusin", (e) => {
    const li = stackOf(e.target)
    if (quiet || !li || leaving(li) || dismissed === li.id) return
    if (e.target.matches(":focus-visible")) openStack(li, "focus")
  })
  root.addEventListener("focusout", (e) => {
    const to = e.relatedTarget
    // no relatedTarget: a × that was removed, or another window; not leaving
    if (!(to instanceof Node)) return
    const open = stackEl()
    if (open && holdsValues(e.target)) {
      if (holdsValues(to) || open.contains(to)) return
      via.focus = false
      if (!via.hover && !via.tap) closeStack()
      return
    }
    const li = stackOf(e.target)
    if (!li || li.contains(to)) return
    if (dismissed === li.id) dismissed = null
    if (li.id !== stackId || holdsValues(to)) return
    via.focus = false
    if (!via.hover && !via.tap) closeStack()
  })

  // Without a server: one value leaves, and the stack follows what is left.
  function refreshStack(li, values) {
    const labels = values.map((el) => el.querySelector(".chip-label").textContent)
    li.querySelector("[data-chip-stack-name]").textContent = labels[0]
    li.querySelector("[data-chip-stack-count]").textContent = "+" + (labels.length - 1)
    li.querySelector("[data-chip-stack-values]").textContent = labels.join(", ")
    li.setAttribute("data-edges", String(Math.min(labels.length - 1, 2)))
  }
  function stackToChip(li, value) {
    const front = li.querySelector("[data-chip-stack-front]")
    const parts = [value.querySelector(".chip-label"), value.querySelector("[data-chip-remove]")].filter(Boolean)
    closeStack(false, false)
    li.removeAttribute("data-chip-stack")
    li.removeAttribute("data-edges")
    li.className = [...front.classList].filter((c) => c !== "chip-stack-front").join(" ")
    li.replaceChildren(...parts)
  }
  function removeValue(index, item) {
    measure()
    const here = (el) => el.dataset.index === index
    live("[data-chip-value]").filter((el) => here(el) && el.dataset.value === item).forEach((el) => exit(el, true))
    const stack = live(STACK).find(here)
    const left = stack ? stackValues(stack) : []
    if (left.length > 1) refreshStack(stack, left)
    else if (left.length === 1) stackToChip(stack, left[0])
    else live("[data-chip], [data-chip-copy]").filter(here).forEach((el) => exit(el, true))
    sync(true)
  }

  root.addEventListener("click", (e) => {
    // a mouse click on a stack hover opened changes nothing; Enter / Space
    // (e.detail === 0) and a tap toggle it
    const opener = e.target.closest("[data-chip-stack-open]")
    if (opener) {
      clearTimeout(openTimer)
      const li = opener.closest(STACK)
      const keyboard = e.detail === 0
      const touch = lastPointer === "touch" || !canHover()
      if (stackId !== li.id) {
        dismissed = null
        openStack(li, keyboard ? "focus" : touch ? "tap" : "hover")
      } else if (keyboard || touch) {
        dismissed = li.id
        closeStack(keyboard)
      }
      return
    }
    // data-chip-row-clear (e.g. a "Clear all" action): cancelable chip-clear
    const clear = e.target.closest("[data-chip-row-clear]")
    if (clear) {
      const allowed = root.dispatchEvent(new CustomEvent("chip-clear", { bubbles: true, cancelable: true }))
      if (clear.hasAttribute("phx-click") || !allowed) return
      measure()
      live("[data-chip], [data-chip-copy]").forEach((el) => exit(el, true))
      sync(true)
      return
    }
    const btn = e.target.closest("[data-chip-remove]")
    if (!btn) return
    // a value of a stack: in its panel, or flat in the +N popover
    const value = btn.closest("[data-chip-value]")
    const chip = value || btn.closest("[data-chip], [data-chip-copy]")
    if (leaving(chip)) return
    const copy = chip.hasAttribute("data-chip-copy")
    const stack = value && !copy ? value.closest(STACK) : null
    const pointer = e.detail > 0
    if (pointer && lastPointer !== "touch") unsettle()
    if (stack) {
      refocus = { stack: stack.id, pos: stackValues(stack).filter((el) => !el.hidden).indexOf(value), pointer }
      stuck = via.hover
    } else {
      refocus = { copy, pos: visible(copy ? "[data-chip-copy]" : "[data-chip]").indexOf(chip), pointer }
    }
    const of = value ? value.dataset.chipOf : chip.dataset.value
    const detail = { value: of == null ? null : of, index: Number(chip.dataset.index) }
    if (value) detail.item = value.dataset.value == null ? null : value.dataset.value
    const allowed = root.dispatchEvent(new CustomEvent("chip-remove", { bubbles: true, cancelable: true, detail }))
    // LiveView (phx-click) removes it on the server; its phx-remove starts the exit
    if (btn.hasAttribute("phx-click")) return
    if (!allowed) { refocus = null; stuck = false; return }
    if (value) { removeValue(chip.dataset.index, value.dataset.value); return }
    measure()
    live("[data-chip], [data-chip-copy]")
      .filter((el) => el.dataset.index === chip.dataset.index)
      .forEach((el) => exit(el, true))
    sync(true)
  })

  // LiveView: a chip (or the actions) the patch removed runs its phx-remove,
  // which dispatches chip-exit right after the hook's updated() - on every
  // patch that leaves it out until it's gone, each one a removal to come
  root.addEventListener("chip-exit", (e) => {
    const el = e.target.closest && e.target.closest("[data-chip-value], [data-chip], [data-chip-copy], [data-chip-row-actions]")
    if (!el || !root.contains(el)) return
    lvLeaving.set(el, (lvLeaving.get(el) || 0) + 1)
    exit(el, false)
    schedule()
  })

  // dead views: chips added or removed by other scripts animate too
  const mo = typeof MutationObserver !== "undefined" ? new MutationObserver(schedule) : null
  if (mo) mo.observe(root, { childList: true, subtree: true })
  const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(() => sync(false)) : null
  if (ro) ro.observe(root)
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => sync(false))
  const api = {
    refresh: () => sync(true),
    beforeUpdate: measure,
    updated: schedule,
    closeStack: () => closeStack(),
    destroy() {
      if (ro) ro.disconnect()
      if (mo) mo.disconnect()
      clearTimeout(holdTimer)
      lvLeaving.clear()
      document.removeEventListener("pointermove", onSettle)
      closeStack(false, false)
      pop.set(false)
    },
  }
  sync(false)
  ready = true
  root.__sdChipRow = api
  return api
}

// ---- Data table (<.data_table>) ---------------------------------------------
// The server owns what the table shows (rows, sort, ticked rows); this is the
// browser side. A click on a row, or Enter on it, pushes dt:open with its id -
// not on links, buttons, inputs, labels or [data-row-ignore], not in a popover
// (a chip row's +N panel: in the row's DOM, but in the top layer on screen),
// and not a click that ends with text selected; Cmd/Ctrl-click and middle
// click open its data-href in a new tab. A row's checkbox pushes dt:select
// with `shift` (Shift-click doesn't select text; a click anywhere in the
// checkbox cell ticks it). The rows' checkboxes follow the server's data-selected after
// every patch (unless a tick is still on its way), and the header checkbox -
// its own phx-click pushes dt:select_all - shows ticked or half-ticked from
// them. With data-more, the end coming within ~200px (an IntersectionObserver
// on [data-dt-sentinel]) pushes dt:more once, until the reply. With
// data-scroll-key the body's scroll position lives in sessionStorage, and a
// new data-view (sort, search, filters) starts it at the top. The row marked
// data-active is scrolled into view when it changes. Without a hook (a
// dead view) each push is a `shadcn:data-table` event, `{ event, payload }`;
// dt:more then waits for the page to change the rows before asking again.
const ROW_IGNORE = "a, button, input, select, textarea, label, summary, [contenteditable], [role=button], [data-row-ignore], [popover]"
function initLiveTable(root, hook) {
  if (root.__sdTable) { if (hook) root.__sdTable.hook = hook; return root.__sdTable }
  const scroller = () => root.querySelector("[data-dt-scroll]")
  const rows = () => [...root.querySelectorAll("[data-dt-row]")]
  const boxOf = (row) => row.querySelector("[data-dt-select]")
  let pending = 0 // pushes waiting for their reply
  const ticks = new Map() // row id -> checked, for ticks whose reply hasn't come

  const push = (event, payload, onReply) => {
    payload = Object.assign({ table: root.id }, payload)
    root.dispatchEvent(new CustomEvent("shadcn:data-table", { bubbles: true, detail: { event, payload } }))
    const h = api.hook
    // a dead view answers by changing the rows (see the observer below)
    if (!h) return
    pending++
    const done = () => {
      pending = Math.max(0, pending - 1)
      if (!pending) { ticks.clear(); syncRows() }
      if (onReply) onReply()
    }
    const target = root.getAttribute("phx-target")
    const sent = target ? h.pushEventTo(target, event, payload) : h.pushEvent(event, payload)
    if (sent && typeof sent.then === "function") sent.then(done, done)
    else done()
  }

  // the header checkbox follows the rows; the rows follow the server
  const syncHead = () => {
    const all = root.querySelector("[data-dt-select-all]")
    if (!all) return
    const boxes = rows().map(boxOf).filter(Boolean)
    const on = boxes.filter((b) => b.checked).length
    all.checked = boxes.length > 0 && on === boxes.length
    all.indeterminate = on > 0 && on < boxes.length
  }
  // (a re-render that comes before a tick's reply keeps that tick)
  const syncRows = () => {
    rows().forEach((row) => {
      const b = boxOf(row)
      if (b) b.checked = ticks.has(row.dataset.id) ? ticks.get(row.dataset.id) : row.hasAttribute("data-selected")
    })
    syncHead()
  }

  // scroll a row into the body's view, below the sticky header
  const ensureVisible = (row) => {
    const s = scroller()
    if (!s || s.scrollHeight <= s.clientHeight + 1) { row.scrollIntoView({ block: "nearest" }); return }
    const head = root.querySelector("thead")
    const box = s.getBoundingClientRect()
    const top = box.top + (head ? head.offsetHeight : 0)
    const r = row.getBoundingClientRect()
    if (r.top < top) s.scrollTop -= top - r.top
    else if (r.bottom > box.bottom) s.scrollTop += r.bottom - box.bottom
  }

  const open = (row, newTab) => {
    if (newTab) { if (row.dataset.href) window.open(row.dataset.href, "_blank", "noopener"); return }
    push("dt:open", { id: row.dataset.id })
  }
  const textSelected = (row) => {
    const sel = window.getSelection && window.getSelection()
    return !!sel && !sel.isCollapsed && sel.toString().trim() !== "" &&
      (row.contains(sel.anchorNode) || row.contains(sel.focusNode))
  }
  // tick a row's checkbox as a click on it would (keeping Shift)
  const tick = (box, shiftKey) =>
    box.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, shiftKey }))

  root.addEventListener("mousedown", (e) => {
    // Shift-click ticks a range: don't extend a text selection
    if (e.shiftKey && e.target.closest("[data-dt-select], .data-table-check")) e.preventDefault()
    // a middle click opens a tab: no autoscroll
    if (e.button === 1) {
      const row = e.target.closest("[data-dt-row]")
      if (row && row.dataset.href && !e.target.closest(ROW_IGNORE)) e.preventDefault()
    }
  })
  root.addEventListener("click", (e) => {
    const box = e.target.closest("[data-dt-select]")
    if (box) {
      const row = box.closest("[data-dt-row]")
      if (!row) return
      if (e.shiftKey) { const s = window.getSelection && window.getSelection(); if (s) s.removeAllRanges() }
      if (api.hook) ticks.set(row.dataset.id, box.checked)
      syncHead()
      push("dt:select", { id: row.dataset.id, shift: e.shiftKey })
      return
    }
    const row = e.target.closest("[data-dt-row]")
    if (!row || !root.contains(row)) return
    const cell = e.target.closest(".data-table-check")
    if (cell) { const b = boxOf(row); if (b) tick(b, e.shiftKey); return }
    if (e.target.closest(ROW_IGNORE) || textSelected(row)) return
    open(row, e.metaKey || e.ctrlKey)
  })
  root.addEventListener("auxclick", (e) => {
    if (e.button !== 1) return
    const row = e.target.closest("[data-dt-row]")
    if (row && !e.target.closest(ROW_IGNORE)) { e.preventDefault(); open(row, true) }
  })
  // a focused row: Enter opens it, Up/Down move between rows, Space ticks it
  root.addEventListener("keydown", (e) => {
    const row = e.target instanceof Element && e.target.matches("[data-dt-row]") ? e.target : null
    if (!row || e.altKey) return
    if (e.key === "Enter") {
      e.preventDefault()
      open(row, (e.metaKey || e.ctrlKey) && !!row.dataset.href)
    } else if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      const list = rows()
      const next = list[list.indexOf(row) + (e.key === "ArrowDown" ? 1 : -1)]
      if (!next) return
      e.preventDefault()
      next.focus({ preventScroll: true })
      ensureVisible(next)
    } else if (e.key === " ") {
      const b = boxOf(row)
      if (!b || b.offsetParent === null) return
      e.preventDefault()
      tick(b, e.shiftKey)
    }
  })

  // scroll position, kept per data-scroll-key with the view it belongs to
  // ("y" or "y view"); restored for the same view once the rows allow (more
  // rows may have to load first), unless the person scrolls themself
  const storeKey = () => (root.dataset.scrollKey ? "data-table:scroll:" + root.dataset.scrollKey : null)
  let restoreTo = null
  {
    const key = storeKey()
    let saved = null
    try { saved = key && sessionStorage.getItem(key) } catch (_e) { /* storage blocked */ }
    const [y, savedView] = String(saved || "").split(" ")
    if (parseInt(y, 10) > 0 && (savedView === undefined || savedView === (root.dataset.view || ""))) {
      restoreTo = parseInt(y, 10)
    }
  }
  const restore = () => {
    const s = scroller()
    if (restoreTo === null || !s) return
    s.scrollTop = restoreTo
    if (Math.abs(s.scrollTop - restoreTo) <= 1 || !root.hasAttribute("data-more")) restoreTo = null
  }
  let saveQueued = false
  root.addEventListener("scroll", (e) => {
    if (e.target !== scroller()) return
    const key = storeKey()
    if (!key || saveQueued || restoreTo !== null) return
    saveQueued = true
    requestAnimationFrame(() => {
      saveQueued = false
      const s = scroller()
      const value = String(Math.round(s ? s.scrollTop : 0)) + (root.dataset.view ? " " + root.dataset.view : "")
      try { sessionStorage.setItem(key, value) } catch (_e) { /* storage blocked */ }
    })
  }, { capture: true, passive: true })
  for (const type of ["wheel", "touchstart", "pointerdown", "keydown"]) {
    root.addEventListener(type, () => { restoreTo = null }, { capture: true, passive: true })
  }

  // more rows: the sentinel spans the spinner and the 200px above it
  let loading = false
  let watched = null
  const sentinelInView = () => {
    const el = root.querySelector("[data-dt-sentinel]")
    if (!el || !root.hasAttribute("data-more")) return false
    const r = el.getBoundingClientRect()
    let top = 0
    let bottom = window.innerHeight
    for (let p = el.parentElement; p && p !== document.documentElement; p = p.parentElement) {
      if (/auto|scroll|hidden|clip/.test(getComputedStyle(p).overflowY)) {
        const pr = p.getBoundingClientRect()
        top = Math.max(top, pr.top)
        bottom = Math.min(bottom, pr.bottom)
      }
    }
    return r.bottom > top && r.top < bottom
  }
  const loadMore = () => {
    if (loading || !sentinelInView()) return
    loading = true
    // once replied, the new rows may still leave the end in view: go on
    push("dt:more", {}, () => { loading = false; setTimeout(loadMore, 0) })
  }
  const io = typeof IntersectionObserver !== "undefined"
    ? new IntersectionObserver((entries) => { if (entries.some((en) => en.isIntersecting)) loadMore() })
    : null
  // a dead view has no reply: rows added (or the end gone) answer dt:more
  const mo = typeof MutationObserver !== "undefined"
    ? new MutationObserver(() => {
        if (api.hook || !loading) return
        loading = false
        watchSentinel()
        setTimeout(loadMore, 0)
      })
    : null
  if (mo) mo.observe(root, { childList: true, subtree: true })
  const watchSentinel = () => {
    const el = root.querySelector("[data-dt-sentinel]")
    if (el === watched) return
    if (watched && io) io.unobserve(watched)
    watched = el
    if (el && io) io.observe(el)
  }

  // a new sort, search or filter (data-view) starts the body at the top
  let view = root.dataset.view
  const syncView = () => {
    if (root.dataset.view === view) return
    view = root.dataset.view
    restoreTo = null
    const s = scroller()
    if (s) s.scrollTop = 0
  }

  let lastActive = null
  const syncActive = (force) => {
    const row = root.querySelector("[data-dt-row][data-active]")
    const id = row ? row.dataset.id : null
    if (row && (force || id !== lastActive)) ensureVisible(row)
    lastActive = id
  }

  const api = {
    hook: hook || null,
    refresh() {
      syncRows()
      syncView()
      restore()
      syncActive(false)
      watchSentinel()
      if (!loading) loadMore()
    },
    destroy() {
      if (io) io.disconnect()
      if (mo) mo.disconnect()
      delete root.__sdTable
    },
  }
  root.__sdTable = api
  syncRows()
  restore()
  syncActive(true)
  watchSentinel()
  return api
}

// ---- Section nav (<.section_nav>) -------------------------------------------
// Marks the section in view: the last one whose top has passed the bottom of
// the page's pinned header ([data-sticky-top]), or the last one once the page
// is scrolled to the bottom. Choosing one scrolls there (smoothly, or at once
// under reduced motion), keeps it marked until the scroll settles (and after,
// until the person scrolls on: near the bottom it may not reach the header)
// and moves focus to it. side: the list pins just under that header
// (--section-nav-top) and, over 10 sections, filters by section and group
// name. select: a listbox under a full-width trigger naming the section.
const SECTION_GAP = 16 // between the pinned header and a chosen section
function initSectionNav(root) {
  if (root.__sdSectionNav) return root.__sdSectionNav
  const select = root.dataset.variant === "select"
  const entries = () => [...root.querySelectorAll("[data-section]")]
  const sectionEls = () => {
    const seen = new Set()
    return entries()
      .map((e) => e.dataset.section)
      .filter((id) => !seen.has(id) && seen.add(id))
      .map((id) => document.getElementById(id))
      .filter(Boolean)
  }
  // the element the sections scroll in (the app shell's #main), or null: the window
  const scroller = () => {
    const from = sectionEls()[0] || root
    const main = from.closest("#main")
    if (main) return main
    for (let p = from.parentElement; p && p !== document.body && p !== document.documentElement; p = p.parentElement) {
      const o = getComputedStyle(p).overflowY
      if (o === "auto" || o === "scroll") return p
    }
    return null
  }
  const header = () => (scroller() || document).querySelector("[data-sticky-top]")
  const line = () => {
    const h = header()
    if (h) return h.getBoundingClientRect().bottom
    const s = scroller()
    return s ? s.getBoundingClientRect().top : 0
  }
  const current = () => {
    const els = sectionEls()
    if (!els.length) return null
    const s = scroller()
    const y = s ? s.scrollTop : window.scrollY
    const max = s ? s.scrollHeight - s.clientHeight : document.documentElement.scrollHeight - window.innerHeight
    if (y > 0 && y >= max - 2) return els[els.length - 1].id
    const edge = line() + SECTION_GAP + 2
    let cur = els[0]
    for (const el of els) {
      if (el.getBoundingClientRect().top <= edge) cur = el
      else break
    }
    return cur.id
  }

  let locked = null
  let marked = null
  // a chosen section the page couldn't bring up to the header (it hit the
  // bottom) stays marked until the person scrolls on: { id, y }
  let chosen = null
  const mark = (id) => {
    const changed = id !== marked
    marked = id
    let hit = null
    entries().forEach((e) => {
      const on = e.dataset.section === id
      if (on) hit = e
      if (select) e.setAttribute("aria-selected", String(on))
      else if (on) e.setAttribute("aria-current", "true")
      else e.removeAttribute("aria-current")
    })
    if (!hit) return
    if (select) {
      const label = root.querySelector("[data-section-current]")
      if (label && label.textContent !== hit.dataset.label) label.textContent = hit.dataset.label
    } else if (changed && root.scrollHeight > root.clientHeight) {
      // keep the marked entry in view in a list that scrolls on its own
      const box = root.getBoundingClientRect()
      const r = hit.getBoundingClientRect()
      if (r.top < box.top) root.scrollTop -= box.top - r.top
      else if (r.bottom > box.bottom) root.scrollTop += r.bottom - box.bottom
    }
  }
  const scrollY = () => { const s = scroller(); return s ? s.scrollTop : window.scrollY }
  const update = () => {
    if (locked) return
    if (chosen && Math.abs(scrollY() - chosen.y) < 2) return mark(chosen.id)
    chosen = null
    const id = current()
    if (id) mark(id)
  }

  // the chosen section stays marked until the scroll has been still 150ms
  let settleTimer = null
  const settle = () => {
    clearTimeout(settleTimer)
    settleTimer = setTimeout(() => {
      chosen = { id: locked, y: scrollY() }
      locked = null
      update()
    }, 150)
  }
  let queued = false
  const onScroll = (e) => {
    const s = scroller()
    if (e.target !== (s || document)) return
    if (locked) settle()
    if (queued) return
    queued = true
    requestAnimationFrame(() => { queued = false; update() })
  }
  window.addEventListener("scroll", onScroll, { capture: true, passive: true })

  const choose = (id) => {
    const el = document.getElementById(id)
    if (!el) return
    locked = id
    mark(id)
    const s = scroller()
    const delta = el.getBoundingClientRect().top - (line() + SECTION_GAP)
    const behavior = reducedMotion() ? "auto" : "smooth"
    if (s) s.scrollTo({ top: s.scrollTop + delta, behavior })
    else window.scrollTo({ top: window.scrollY + delta, behavior })
    settle()
    if (!el.hasAttribute("tabindex")) el.setAttribute("tabindex", "-1")
    el.setAttribute("data-section-focus", "")
    el.focus({ preventScroll: true })
  }

  // side: pin under the page's pinned header, level with the first card
  const pin = () => {
    if (select) return
    const h = header()
    let top = SECTION_GAP
    if (h) {
      const cs = getComputedStyle(h)
      if (cs.position === "sticky") top = (parseFloat(cs.top) || 0) + h.offsetHeight + SECTION_GAP
    }
    const value = Math.round(top) + "px"
    if (root.style.getPropertyValue("--section-nav-top") !== value) root.style.setProperty("--section-nav-top", value)
  }
  const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(() => { pin(); update() }) : null
  const watchHeader = () => { const h = header(); if (ro && h) ro.observe(h) }

  // side, over 10 sections: filter by section or group name
  let query = ""
  const filter = () => {
    const q = query.trim().toLowerCase()
    let any = false
    root.querySelectorAll(".section-nav-group").forEach((g) => {
      const groupHit = !!q && (g.dataset.groupLabel || "").toLowerCase().includes(q)
      let shown = 0
      g.querySelectorAll("[data-section]").forEach((a) => {
        const hit = !q || groupHit || (a.dataset.label || "").toLowerCase().includes(q)
        if (a.hidden === hit) a.hidden = !hit
        if (hit) shown++
      })
      g.hidden = shown === 0
      if (shown) any = true
    })
    const none = root.querySelector("[data-section-none]")
    if (none) none.hidden = any
  }
  root.addEventListener("input", (e) => {
    if (!e.target.matches("[data-section-filter]")) return
    e.stopPropagation() // not a form field: keep it away from phx-change
    query = e.target.value
    filter()
  })
  root.addEventListener("change", (e) => { if (e.target.matches("[data-section-filter]")) e.stopPropagation() })

  const menu = select
    ? disclosure(root, {
        trigger: "[data-section-trigger]",
        panel: "[data-section-panel]",
        item: "[data-section-panel] [data-section]",
      }, { flipTo: "start", pick: "[data-section]" })
    : null
  root.addEventListener("click", (e) => {
    const entry = e.target.closest("[data-section]")
    if (!entry || !root.contains(entry)) return
    e.preventDefault()
    choose(entry.dataset.section)
  })

  const api = {
    refresh() {
      if (menu) menu.sync()
      if (query) filter()
      pin()
      watchHeader()
      if (locked) mark(locked)
      else { marked = null; update() }
    },
    destroy() {
      window.removeEventListener("scroll", onScroll, { capture: true })
      if (ro) ro.disconnect()
      clearTimeout(settleTimer)
      delete root.__sdSectionNav
    },
  }
  root.__sdSectionNav = api
  pin()
  watchHeader()
  update()
  root.setAttribute("data-ready", "")
  return api
}

// <.record_tabs>: one tab stop; Left/Right (Home/End) move between the tabs,
// Enter or Space picks one (its phx-click). One delegated listener.
if (typeof window !== "undefined" && !window.__shadcnRecordTabs) {
  window.__shadcnRecordTabs = true
  document.addEventListener("keydown", (e) => {
    const tab = e.target instanceof Element && e.target.closest("[data-record-tabs] [role=tab]")
    if (!tab || e.altKey || !["ArrowLeft", "ArrowRight", "Home", "End"].includes(e.key)) return
    const list = [...tab.closest("[data-record-tabs]").querySelectorAll("[role=tab]")]
    const rtl = getComputedStyle(tab).direction === "rtl"
    const i = list.indexOf(tab)
    const step = (e.key === "ArrowRight") !== rtl ? 1 : -1
    const j = e.key === "Home" ? 0 : e.key === "End" ? list.length - 1 : (i + step + list.length) % list.length
    e.preventDefault()
    list.forEach((t, k) => { t.tabIndex = k === j ? 0 : -1 })
    list[j].focus()
  })
}

// ---- Dropzone ---------------------------------------------------------------
// <.dropzone>: data-dragging on the zone while files are dragged over it (as
// LiveView's .phx-drop-target-active does since 1.1.1x, for every version),
// and a disabled zone refuses the drop. A LiveView upload's drop is
// LiveView's own (phx-drop-target). A plain form's zone (data-dropzone=
// "plain") takes the drop itself: the files its input accepts go on the input
// (added to the chosen ones when it's multiple), input + change fire, and the
// zone names the chosen files (data-chosen on the root, the names in
// [data-dropzone-chosen]).
function acceptsFile(accept, file) {
  const types = (accept || "").split(",").map((t) => t.trim().toLowerCase()).filter(Boolean)
  const name = file.name.toLowerCase()
  const type = (file.type || "").toLowerCase()
  return !types.length || types.some((t) =>
    t.startsWith(".") ? name.endsWith(t) : t.endsWith("/*") ? type.startsWith(t.slice(0, -1)) : type === t)
}

function initDropzone(root) {
  if (root.__sdDropzone) return root.__sdDropzone
  const area = root.querySelector("[data-dropzone-area]")
  if (!area) return null
  const plain = root.dataset.dropzone === "plain"
  const input = () => area.querySelector("input[type=file]")
  const disabled = () => root.hasAttribute("data-disabled")
  const hasFiles = (e) => !!e.dataTransfer && [...e.dataTransfer.types].includes("Files")
  // enter/leave fire for every child the pointer crosses: count them
  let depth = 0
  const dragging = (on) => { if (area.hasAttribute("data-dragging") !== on) area.toggleAttribute("data-dragging", on) }
  const onEnter = (e) => { if (hasFiles(e)) { depth++; dragging(!disabled()) } }
  const onLeave = (e) => { if (hasFiles(e) && --depth <= 0) { depth = 0; dragging(false) } }
  const onOver = (e) => {
    if (!hasFiles(e)) return
    e.preventDefault() // lets the drop land here
    e.dataTransfer.dropEffect = disabled() ? "none" : "copy"
  }
  // never the browser opening the file (LiveView's own drop listener still runs)
  const onDrop = (e) => {
    depth = 0
    dragging(false)
    if (!hasFiles(e)) return
    e.preventDefault()
    const el = input()
    if (!plain || disabled() || !el || el.disabled) return
    let files = [...e.dataTransfer.files].filter((f) => acceptsFile(el.accept, f))
    if (!files.length) return
    if (!el.multiple) files = files.slice(0, 1)
    const dt = new DataTransfer()
    if (el.multiple) [...el.files].forEach((f) => dt.items.add(f))
    files.forEach((f) => dt.items.add(f))
    el.files = dt.files
    el.dispatchEvent(new Event("input", { bubbles: true }))
    el.dispatchEvent(new Event("change", { bubbles: true }))
  }
  const showChosen = () => {
    const el = input()
    const out = root.querySelector("[data-dropzone-chosen]")
    if (!el || !out) return
    const names = [...el.files].map((f) => f.name)
    out.textContent = names.join(", ")
    out.hidden = !names.length
    root.toggleAttribute("data-chosen", names.length > 0)
  }
  // form.reset() clears the files without a change event
  const form = plain && input() && input().form
  const onReset = () => setTimeout(showChosen)
  area.addEventListener("dragenter", onEnter)
  area.addEventListener("dragleave", onLeave)
  area.addEventListener("dragover", onOver)
  area.addEventListener("drop", onDrop)
  if (plain) area.addEventListener("change", showChosen)
  if (form) form.addEventListener("reset", onReset)
  root.__sdDropzone = {
    destroy() {
      area.removeEventListener("dragenter", onEnter)
      area.removeEventListener("dragleave", onLeave)
      area.removeEventListener("dragover", onOver)
      area.removeEventListener("drop", onDrop)
      area.removeEventListener("change", showChosen)
      if (form) form.removeEventListener("reset", onReset)
      delete root.__sdDropzone
    },
  }
  return root.__sdDropzone
}

// ---- Code block (<.code_block>) ---------------------------------------------
// The copy button copies the block's plain text: each line's text joined with
// "\n" (line numbers and diff markers are CSS generated content, so they never
// get in; pre-highlighted markup is reduced to its text; an empty line holds a
// "\n" for selections, dropped here), or the root's data-copy-text when the
// server set one. Then the button shows its check (data-copied, its label
// becomes "Copied") and the block's polite live region says so, for 2s. One
// listener on the root, so a LiveView patch that replaces the button keeps
// working; the component keeps data-copied / aria-label across patches.
const CODE_COPIED_MS = 2000
const CODE_BLOCK = '[data-slot="code-block"]'

function codeBlockText(root) {
  if (root.hasAttribute("data-copy-text")) return root.getAttribute("data-copy-text")
  return [...root.querySelectorAll('[data-slot="code-block-line-content"]')]
    .filter((el) => el.closest(CODE_BLOCK) === root)
    .map((el) => el.textContent.replace(/\n$/, ""))
    .join("\n")
}

// navigator.clipboard needs a secure context (https, localhost) and may be
// refused (an iframe without clipboard-write); then a selected offscreen
// textarea and execCommand("copy") (focus comes back).
function copyToClipboard(text) {
  const legacy = () => legacyCopy(text)
  if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text).catch(legacy)
  return legacy()
}

function legacyCopy(text) {
  return new Promise((resolve, reject) => {
    const back = document.activeElement
    const ta = document.createElement("textarea")
    ta.value = text
    ta.setAttribute("readonly", "")
    ta.style.position = "fixed"
    ta.style.insetInlineStart = "-9999px"
    document.body.appendChild(ta)
    ta.select()
    let ok = false
    try { ok = document.execCommand("copy") } catch (_e) { ok = false }
    ta.remove()
    if (back instanceof HTMLElement) back.focus({ preventScroll: true })
    ok ? resolve() : reject(new Error("copy failed"))
  })
}

function initCodeBlock(root) {
  if (root.__sdCodeBlock) return root.__sdCodeBlock
  let timer = null
  const onClick = (e) => {
    const btn = e.target instanceof Element && e.target.closest('[data-slot="code-block-copy"]')
    if (!btn || btn.closest(CODE_BLOCK) !== root || btn.disabled) return
    const text = codeBlockText(root)
    copyToClipboard(text).then(() => {
      // the button may have been re-rendered while the copy ran
      const live = root.querySelector('[data-slot="code-block-copy"]') || btn
      const status = root.querySelector("[data-code-block-status]")
      const copied = live.dataset.copiedLabel || "Copied"
      clearTimeout(timer)
      live.setAttribute("data-copied", "")
      live.setAttribute("aria-label", copied)
      if (status) status.textContent = copied
      root.dispatchEvent(new CustomEvent("code-block:copied", { bubbles: true, detail: { text } }))
      timer = setTimeout(() => {
        live.removeAttribute("data-copied")
        live.setAttribute("aria-label", live.dataset.copyLabel || "Copy")
        if (status) status.textContent = ""
      }, CODE_COPIED_MS)
    }).catch(() => {})
  }
  root.addEventListener("click", onClick)
  root.__sdCodeBlock = {
    destroy() {
      root.removeEventListener("click", onClick)
      clearTimeout(timer)
      delete root.__sdCodeBlock
    },
  }
  return root.__sdCodeBlock
}

// ---- Message scroller (<.message_scroller>) ----------------------------------
// The transcript's one scroll region, as shadcn/ui's Message Scroller.
//   • Opens once there are rows and the viewport has a size (a scroller in a
//     closed sheet waits): at the end, the start, or the last anchored turn
//     at the top (the end when that turn fits). Until then data-pending-scroll
//     keeps it invisible.
//   • following: the reader is at the live edge. Growing content (a streaming
//     reply, a new row) keeps the end in view while it holds. Scrolling away
//     (wheel, touch, keys, the scrollbar) drops it; scrolling back to the end
//     or the button brings it back. Our own scrollTop writes are told apart
//     from the reader's by the value they leave.
//   • A new anchored turn (appended after opening) goes to the top, `peek` px
//     of the row above still showing; the spacer under the log makes room for
//     it and shrinks as the reply below fills that room.
//   • Otherwise any change (rows prepended "at: 0", an image loading above)
//     keeps the first visible row where it was (native scroll anchoring is
//     off in the CSS, so every browser behaves the same).
//   • data-scrollable ("start", "end", "start end") on the viewport and the
//     frame; each button is active (data-active, not inert, a tab stop) while
//     there is something its way (the end button not while following).
// Observers (content resize, child changes, viewport resize) drive it, so it
// works the same in dead views, on LiveView patches and in streams.
const SCROLL_EDGE = 8
function initMessageScroller(root) {
  if (root.__sdScroller) return root.__sdScroller
  const viewport = root.querySelector("[data-slot=message-scroller-viewport]")
  const content = viewport && viewport.querySelector("[data-slot=message-scroller-content]")
  if (!content) return null
  const spacer = viewport.querySelector("[data-slot=message-scroller-spacer]")
  const follows = root.dataset.follow !== "false"
  const peek = () => { const n = parseFloat(root.dataset.peek); return Number.isFinite(n) ? n : 64 }
  const items = () => content.querySelectorAll("[data-slot=message-scroller-item]")
  const lastAnchor = () => {
    const all = content.querySelectorAll("[data-slot=message-scroller-item][data-scroll-anchor=true]")
    return all[all.length - 1] || null
  }
  const maxTop = () => Math.max(0, viewport.scrollHeight - viewport.clientHeight)
  const atEnd = () => maxTop() - viewport.scrollTop <= SCROLL_EDGE
  const atStart = () => viewport.scrollTop <= SCROLL_EDGE
  const viewTop = () => viewport.getBoundingClientRect().top + viewport.clientTop
  // an element's offset in the scrolled content (independent of scrollTop)
  const offsetOf = (el) => el.getBoundingClientRect().top - viewTop() + viewport.scrollTop

  let opened = false
  let following = false
  let ref = null       // { el, offset }: the first visible row and where it sat
  let lastRow = null   // the last row at the previous check
  let room = null      // the live anchor the spacer makes room for
  let lastSet = null   // the scrollTop our last write left (null: the reader moved it since)
  let smoothing = null // { y, end }: a smooth scroll of ours in flight
  let smoothTimer = null
  let touching = false
  let dragging = false
  let seen = new WeakSet()
  let seenAny = false

  const setScroll = (y) => {
    viewport.scrollTop = Math.max(0, y)
    lastSet = viewport.scrollTop
  }
  const setAttr = (el, name, value) => {
    if (value == null) { if (el.hasAttribute(name)) el.removeAttribute(name) }
    else if (el.getAttribute(name) !== value) el.setAttribute(name, value)
  }
  const reveal = () => {
    setAttr(viewport, "data-pending-scroll", null)
    setAttr(root, "data-pending-scroll", null)
  }

  // the first row whose bottom is below the viewport's top (binary search)
  const remember = () => {
    const list = items()
    const top = viewTop()
    let lo = 0
    let hi = list.length - 1
    let hit = null
    while (lo <= hi) {
      const mid = (lo + hi) >> 1
      if (list[mid].getBoundingClientRect().bottom > top + 1) { hit = list[mid]; hi = mid - 1 }
      else lo = mid + 1
    }
    ref = hit ? { el: hit, offset: hit.getBoundingClientRect().top - top } : null
  }

  const roomFor = (anchor) => {
    if (!spacer) return
    const current = spacer.offsetHeight
    let need = 0
    if (anchor && anchor.isConnected) {
      const target = offsetOf(anchor) - peek()
      need = Math.max(0, Math.ceil(target + viewport.clientHeight - (viewport.scrollHeight - current)))
    }
    if (need !== current) spacer.style.height = need ? need + "px" : ""
  }

  const sync = () => {
    const s = !atStart()
    const e = !atEnd()
    const scrollable = [s && "start", e && "end"].filter(Boolean).join(" ") || null
    setAttr(viewport, "data-scrollable", scrollable)
    setAttr(root, "data-scrollable", scrollable)
    const auto = smoothing && smoothing.end ? "" : null
    setAttr(viewport, "data-autoscrolling", auto)
    setAttr(root, "data-autoscrolling", auto)
    root.querySelectorAll("[data-slot=message-scroller-button]").forEach((b) => {
      const on = b.dataset.direction === "start" ? s : e && !following && !(smoothing && smoothing.end)
      if (b.dataset.active === String(on)) return
      if (!on && b.contains(document.activeElement)) viewport.focus({ preventScroll: true })
      b.dataset.active = String(on)
      b.inert = !on
      b.tabIndex = on ? 0 : -1
    })
  }

  const land = () => {
    clearTimeout(smoothTimer)
    if (!smoothing) return
    const end = smoothing.end
    smoothing = null
    if (end) { setScroll(maxTop()); following = follows }
    else following = follows && atEnd()
    remember()
    sync()
  }
  const smoothTo = (target) => {
    const y = target === "end" ? maxTop() : Math.max(0, Math.min(target, maxTop()))
    if (reducedMotion() || Math.abs(y - viewport.scrollTop) < 2) {
      smoothing = { y, end: target === "end" }
      return land()
    }
    smoothing = { y, end: target === "end" }
    viewport.scrollTo({ top: y, behavior: "smooth" })
    clearTimeout(smoothTimer)
    smoothTimer = setTimeout(land, 1200)
    sync()
  }
  const cancelSmooth = () => {
    if (!smoothing) return
    clearTimeout(smoothTimer)
    smoothing = null
  }

  const open = () => {
    opened = true
    const anchor = lastAnchor()
    const pos = root.dataset.defaultPosition || "end"
    const fits = (a) => viewport.scrollHeight - offsetOf(a) <= viewport.clientHeight + 1
    if (pos === "start") setScroll(0)
    else if (pos === "last-anchor" && anchor && !fits(anchor)) setScroll(offsetOf(anchor))
    else setScroll(maxTop())
    following = follows && atEnd()
    reveal()
  }

  const reconcile = () => {
    const list = items()
    // a reset stream (another conversation): none of the rows is one we knew
    if (opened && seenAny && list.length && ![...list].some((el) => seen.has(el))) {
      opened = false
      room = null
      roomFor(null)
    }
    if (!opened) {
      if (!list.length) reveal()
      else if (viewport.clientHeight > 0) open()
    } else {
      // a new anchored turn: a row we hadn't seen, after the rows we had (not
      // an older anchor left last because the newest was deleted)
      const anchor = lastAnchor()
      const appended = anchor && !seen.has(anchor) &&
        (!lastRow || !lastRow.isConnected || (lastRow.compareDocumentPosition(anchor) & Node.DOCUMENT_POSITION_FOLLOWING))
      if (appended) {
        room = anchor
        roomFor(room)
        following = false
        smoothTo(offsetOf(anchor) - peek())
      } else {
        roomFor(room)
        if (smoothing) {
          if (smoothing.end) { smoothing.y = maxTop(); viewport.scrollTo({ top: smoothing.y, behavior: "smooth" }) }
        } else if (following && !touching && !dragging) {
          if (Math.abs(viewport.scrollTop - maxTop()) >= 1) setScroll(maxTop())
        } else if (ref && ref.el.isConnected) {
          const delta = ref.el.getBoundingClientRect().top - viewTop() - ref.offset
          if (Math.abs(delta) >= 1) setScroll(viewport.scrollTop + delta)
        }
      }
    }
    // a LiveView join patch can put data-pending-scroll back on a scroller
    // initShadcnDaisyui() already opened on the dead render
    if (opened) reveal()
    seen = new WeakSet(list)
    seenAny = list.length > 0
    lastRow = list[list.length - 1] || null
    if (!smoothing) remember()
    sync()
  }

  const onScroll = () => {
    if (smoothing) {
      if (Math.abs(viewport.scrollTop - smoothing.y) <= 1) land()
      else sync()
      return
    }
    if (lastSet === null || Math.abs(viewport.scrollTop - lastSet) > 1) {
      // the reader scrolled (wheel, touch, keys, scrollbar, a find-in-page)
      lastSet = null
      if (touching || dragging) { if (!atEnd()) following = false }
      else following = follows && atEnd()
    }
    remember()
    sync()
  }
  const onWheel = (e) => {
    cancelSmooth()
    if (e.deltaY < 0) following = false
  }
  const onTouchStart = () => { cancelSmooth(); touching = true }
  const onTouchEnd = () => { touching = false; following = follows && atEnd(); sync() }
  const onPointerDown = (e) => {
    // the scrollbar: a press on the viewport itself, past its content box
    if (e.target !== viewport) return
    const r = viewport.getBoundingClientRect()
    if (e.clientX - r.left <= viewport.clientWidth && e.clientY - r.top <= viewport.clientHeight) return
    cancelSmooth()
    dragging = true
    following = false
  }
  const onPointerUp = () => {
    if (!dragging) return
    dragging = false
    following = follows && atEnd()
    sync()
  }
  const UP_KEYS = ["ArrowUp", "PageUp", "Home"]
  const onKeyDown = (e) => {
    if (e.defaultPrevented || e.altKey || e.ctrlKey || e.metaKey) return
    const field = e.target instanceof Element && e.target.closest(FIELD)
    if (field || !["ArrowUp", "ArrowDown", "PageUp", "PageDown", "Home", "End", " "].includes(e.key)) return
    cancelSmooth()
    if (UP_KEYS.includes(e.key) || (e.key === " " && e.shiftKey)) following = false
  }
  const onClick = (e) => {
    const b = e.target.closest("[data-slot=message-scroller-button]")
    if (!b || !root.contains(b) || b.dataset.active === "false") return
    scrollTo(b.dataset.direction)
  }
  const scrollTo = (to) => {
    if (!opened) return
    if (to === "start") { following = false; smoothTo(0) }
    else if (to === "end" || to == null) { following = follows; smoothTo("end") }
    else {
      const el = document.getElementById(to)
      if (!el || !content.contains(el)) return
      following = false
      smoothTo(offsetOf(el))
    }
  }
  const onScrollTo = (e) => scrollTo(e.detail && e.detail.to)

  viewport.addEventListener("scroll", onScroll, { passive: true })
  viewport.addEventListener("scrollend", land)
  viewport.addEventListener("wheel", onWheel, { passive: true })
  viewport.addEventListener("touchstart", onTouchStart, { passive: true })
  viewport.addEventListener("touchend", onTouchEnd, { passive: true })
  viewport.addEventListener("touchcancel", onTouchEnd, { passive: true })
  viewport.addEventListener("pointerdown", onPointerDown)
  window.addEventListener("pointerup", onPointerUp)
  root.addEventListener("keydown", onKeyDown)
  root.addEventListener("click", onClick)
  root.addEventListener("shadcn:scroll-to", onScrollTo)
  const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(reconcile) : null
  if (ro) { ro.observe(content); ro.observe(viewport) }
  const mo = new MutationObserver(reconcile)
  mo.observe(content, { childList: true, subtree: true, characterData: true })

  const api = {
    refresh: reconcile,
    scrollTo,
    get following() { return following },
    destroy() {
      viewport.removeEventListener("scroll", onScroll)
      viewport.removeEventListener("scrollend", land)
      viewport.removeEventListener("wheel", onWheel)
      viewport.removeEventListener("touchstart", onTouchStart)
      viewport.removeEventListener("touchend", onTouchEnd)
      viewport.removeEventListener("touchcancel", onTouchEnd)
      viewport.removeEventListener("pointerdown", onPointerDown)
      window.removeEventListener("pointerup", onPointerUp)
      root.removeEventListener("keydown", onKeyDown)
      root.removeEventListener("click", onClick)
      root.removeEventListener("shadcn:scroll-to", onScrollTo)
      if (ro) ro.disconnect()
      mo.disconnect()
      clearTimeout(smoothTimer)
      delete root.__sdScroller
    },
  }
  root.__sdScroller = api
  reconcile()
  return api
}

// ---- Trace (<.trace>) ---------------------------------------------------------
// A row with detail is a disclosure: its trigger's aria-expanded is the only
// state (the CSS opens the detail from it). One delegated listener toggles
// it, so a dead view needs nothing, and in LiveView the component ignores the
// attribute after mount, so the reader's choice survives patches.
if (typeof window !== "undefined" && !window.__shadcnTrace) {
  window.__shadcnTrace = true
  document.addEventListener("click", (e) => {
    const t = e.target instanceof Element && e.target.closest("[data-slot=trace-collapsible-trigger]")
    if (!t || t.disabled) return
    t.setAttribute("aria-expanded", String(t.getAttribute("aria-expanded") !== "true"))
  })
}

// ---- Prompt input (<.prompt_input>) --------------------------------------------
// The chat composer. Enter sends (requestSubmit: LiveView's phx-submit, or
// the browser's) unless Shift is held or an input method is composing; Send
// is aria-disabled and does nothing while there's nothing to send (no text,
// no attached file), and nothing sends while busy (the button is Stop). Once
// the form is submitted, the field clears (after LiveView has read it) and
// keeps focus. A suggestion chip (data-prompt-suggestion) puts its text in
// the field and sends it (data-send="false": only fills it). Files pasted
// into the field go to the upload (LiveView's track-uploads); dragged ones
// are the box's drop target (initDropzone for the highlight). Where CSS
// field-sizing is missing, the field's height follows its content here.
function initPromptInput(root) {
  if (root.__sdPrompt) return root.__sdPrompt
  const field = () => root.querySelector("[data-slot=prompt-input-textarea]")
  const submit = () => root.querySelector("[data-slot=prompt-input-submit]")
  const fileInput = () => root.querySelector("[data-slot=prompt-input-attach] input[type=file]")
  const busy = () => root.hasAttribute("data-busy")
  const hasFiles = () => !!root.querySelector("[data-slot=prompt-input-attachments] [data-slot=attachment]")
  const empty = () => { const f = field(); return !(f && f.value.trim()) && !hasFiles() }
  const nativeSizing = typeof CSS !== "undefined" && !!CSS.supports && CSS.supports("field-sizing", "content")
  const grow = () => {
    const f = field()
    if (!f || nativeSizing) return
    f.style.height = "auto"
    f.style.height = f.scrollHeight + (f.offsetHeight - f.clientHeight) + "px"
  }
  const sync = () => {
    const b = submit()
    if (!b) return
    const off = !busy() && empty()
    if (off !== (b.getAttribute("aria-disabled") === "true")) {
      if (off) b.setAttribute("aria-disabled", "true")
      else b.removeAttribute("aria-disabled")
    }
  }
  const send = () => {
    const f = field()
    if (!f || !f.form || f.disabled || busy() || empty()) return false
    const b = submit()
    f.form.requestSubmit(b && b.type === "submit" && b.form === f.form ? b : undefined)
    return true
  }
  const onKeyDown = (e) => {
    if (e.target !== field() || e.key !== "Enter" || e.shiftKey || e.altKey) return
    if (e.isComposing || e.keyCode === 229) return // an input method is composing
    e.preventDefault()
    send()
  }
  const onInput = (e) => { if (e.target === field()) { grow(); sync() } }
  const onClick = (e) => {
    const b = submit()
    if (b && b.contains(e.target) && b.getAttribute("aria-disabled") === "true") {
      e.preventDefault()
      const f = field()
      if (f) f.focus()
      return
    }
    const chip = e.target.closest("[data-prompt-suggestion]")
    if (!chip || !root.contains(chip) || chip.disabled) return
    const f = field()
    if (!f || f.disabled) return
    f.value = chip.dataset.promptSuggestion
    grow()
    sync()
    if (chip.dataset.send === "false" || busy() || !send()) {
      f.dispatchEvent(new Event("input", { bubbles: true }))
      f.focus()
      f.setSelectionRange(f.value.length, f.value.length)
    }
  }
  const onSubmit = (e) => {
    const f = field()
    if (!f || e.target !== f.form) return
    const refocus = document.activeElement === f || submit() === document.activeElement
    // LiveView (and the browser) read the form during this event: clear after
    setTimeout(() => {
      if (!f.isConnected) return
      f.value = ""
      grow()
      sync()
      if (refocus) f.focus()
    })
  }
  const onPaste = (e) => {
    const input = fileInput()
    if (e.target !== field() || !input || input.disabled || !e.clipboardData) return
    const files = [...e.clipboardData.files]
    if (!files.length) return
    e.preventDefault()
    input.dispatchEvent(new CustomEvent("track-uploads", { bubbles: true, detail: { files } }))
  }
  root.addEventListener("keydown", onKeyDown)
  root.addEventListener("input", onInput)
  root.addEventListener("click", onClick)
  root.addEventListener("paste", onPaste)
  document.addEventListener("submit", onSubmit)
  const drop = root.dataset.dropzone ? initDropzone(root) : null
  const api = {
    refresh() { grow(); sync() },
    destroy() {
      root.removeEventListener("keydown", onKeyDown)
      root.removeEventListener("input", onInput)
      root.removeEventListener("click", onClick)
      root.removeEventListener("paste", onPaste)
      document.removeEventListener("submit", onSubmit)
      if (drop) drop.destroy()
      delete root.__sdPrompt
    },
  }
  root.__sdPrompt = api
  grow()
  sync()
  return api
}

// ---- Public API -----------------------------------------------------------

// Switch the active theme without the light↔dark colour fade flickering.
//
// The CSS only zeroes out transition-duration while <html> carries the
// `theme-transition` class. This helper adds that class, swaps `data-theme` in
// the same tick (so the new theme paints with transitions disabled — no
// flicker), then drops the class on the next frame so hover/focus transitions
// resume. Pass null / "system" to clear the attribute (follow the OS).
//
//   import { setTheme } from "shadcn-daisyui"
//   setTheme("shadcn-dark")
//
// In LiveView, wire it to the standard phx:set-theme event:
//   window.addEventListener("phx:set-theme", (e) => setTheme(e.target.dataset.phxTheme))
export function setTheme(theme) {
  const el = document.documentElement
  el.classList.add("theme-transition")
  if (!theme || theme === "system") el.removeAttribute("data-theme")
  else el.setAttribute("data-theme", theme)
  // Re-enable transitions only after the swapped theme has painted.
  requestAnimationFrame(() =>
    requestAnimationFrame(() => el.classList.remove("theme-transition"))
  )
}

// Wire every component found under `root` (default: whole document). For dead
// views / plain HTML. Safe to call once on page load. Options (as the last
// argument, or the only one): `confirm: true` (or the labels,
// `{ action, cancel }`) opts in to styled confirmations (initConfirmDialog).
//
//   initShadcnDaisyui()  ·  initShadcnDaisyui(el)  ·  initShadcnDaisyui({ confirm: true })
export function initShadcnDaisyui(root, options) {
  if (root && typeof root === "object" && !(root instanceof Node)) { options = root; root = null }
  root = root || document
  root.querySelectorAll("[data-combobox]").forEach((el) => initCombobox(el))
  root.querySelectorAll("[data-select]").forEach(initSelect)
  root.querySelectorAll("[data-command]").forEach((el) => initCommand(el))
  root.querySelectorAll("[data-command-menu]").forEach((el) => initCommandMenu(el))
  root.querySelectorAll("[data-otp]").forEach(initOtp)
  root.querySelectorAll("[data-datepicker]").forEach(initDatepicker)
  root.querySelectorAll("[data-daterange]").forEach(initDaterange)
  root.querySelectorAll("[data-timepicker]").forEach(initTimepicker)
  root.querySelectorAll("[data-range-calendar]").forEach(initRangeCalendar)
  root.querySelectorAll("[data-calendar]").forEach((el) => { if (!el.dataset.built) buildCalendar(el) })
  root.querySelectorAll("[data-datatable]").forEach(initDataTable)
  root.querySelectorAll("[data-carousel]").forEach(initCarousel)
  root.querySelectorAll("[data-resizable]").forEach(initResizable)
  root.querySelectorAll("[data-tab-nav]").forEach(initTabNav)
  root.querySelectorAll("[data-chip-row]").forEach(initChipRow)
  root.querySelectorAll("[data-sticky-top]").forEach(initStickyTop)
  root.querySelectorAll("[data-page-back]").forEach(initPageBack)
  root.querySelectorAll("[data-data-table]").forEach((el) => initLiveTable(el))
  root.querySelectorAll("[data-section-nav]").forEach(initSectionNav)
  root.querySelectorAll("[data-dropzone]").forEach((el) => initDropzone(el))
  root.querySelectorAll('[data-slot="code-block"]').forEach((el) => initCodeBlock(el))
  root.querySelectorAll("[data-slot=message-scroller]").forEach((el) => initMessageScroller(el))
  root.querySelectorAll("[data-slot=prompt-input]").forEach((el) => initPromptInput(el))
  initContextMenu()
  initDock(root)
  if (options && options.confirm) initConfirmDialog(options.confirm === true ? null : options.confirm)
}

// Phoenix LiveView hooks. Attach with phx-hook="ShadcnCombobox" etc.
export const Hooks = {
  // updated(): a patch re-renders the server markup (closed panel, server
  // label); refresh() re-applies the client state and adopts server changes.
  ShadcnCombobox: { mounted() { this.api = initCombobox(this.el, this) }, updated() { this.api && this.api.refresh() } },
  ShadcnSelect: { mounted() { this.api = initSelect(this.el) }, updated() { this.api && this.api.refresh() } },
  // updated(): a patch may change the items (refresh re-filters an open one,
  // or re-reads a server search's answer); destroyed(): drop the shortcut's
  // window listener. The hook pushes `data-on-search`.
  ShadcnCommand: {
    mounted() { this.api = initCommand(this.el, this) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  ShadcnCommandMenu: {
    mounted() { this.api = initCommandMenu(this.el, this) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  ShadcnOtp: { mounted() { initOtp(this.el) } },
  ShadcnContextMenu: { mounted() { initContextMenu() } },
  ShadcnCalendar: { mounted() { if (!this.el.dataset.built) buildCalendar(this.el) } },
  ShadcnDatePicker: { mounted() { this.api = initDatepicker(this.el) }, updated() { this.api && this.api.refresh() } },
  ShadcnDateRange: { mounted() { this.api = initDaterange(this.el) }, updated() { this.api && this.api.refresh() } },
  ShadcnTimePicker: { mounted() { this.api = initTimepicker(this.el) }, updated() { this.api && this.api.refresh() } },
  ShadcnRangeCalendar: { mounted() { initRangeCalendar(this.el) } },
  // Optional since 0.12: server toasts arrive through a window listener.
  ShadcnToaster: { mounted() { toasterSection() } },
  // <.data_table>; updated(): the rows' and header's checkboxes follow the
  // server, the active row comes into view, more rows load if the end shows.
  // (Old [data-datatable] showcase markup still gets the docs demo.)
  ShadcnDataTable: {
    mounted() { this.api = this.el.hasAttribute("data-datatable") ? (initDataTable(this.el), null) : initLiveTable(this.el, this) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.section_nav>: marks the section in view; updated() re-applies it
  ShadcnSectionNav: {
    mounted() { this.api = initSectionNav(this.el) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  ShadcnCarousel: { mounted() { initCarousel(this.el) } },
  ShadcnResizable: { mounted() { initResizable(this.el) } },
  // updated(): re-fit after a patch (labels, counts, the active tab or the
  // chips may have changed); destroyed(): stop observing the row's width.
  ShadcnTabNav: {
    mounted() { this.api = initTabNav(this.el) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  // ShadcnChipRow also animates the patch: beforeUpdate() records where the
  // chips sit, updated() slides / fades them from there.
  ShadcnChipRow: {
    mounted() { this.api = initChipRow(this.el) },
    beforeUpdate() { this.api && this.api.beforeUpdate() },
    updated() { this.api && this.api.updated() },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.sticky_top> / <.page_header>: data-stuck while its scroller is scrolled
  ShadcnStickyTop: {
    mounted() { this.api = initStickyTop(this.el) },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.page_header>'s breadcrumb: Esc goes back
  ShadcnPageBack: {
    mounted() { this.api = initPageBack(this.el) },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.dropzone>: the drag highlight on every LiveView version, a plain form's drop
  ShadcnDropzone: {
    mounted() { this.api = initDropzone(this.el) },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.code_block>: the copy button
  ShadcnCodeBlock: {
    mounted() { this.api = initCodeBlock(this.el) },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.message_scroller>: opening position, following, anchors, prepends;
  // updated() re-checks after a patch (the observers catch the rest), and so
  // does mounted() (initShadcnDaisyui() may have set it up on the dead render)
  ShadcnMessageScroller: {
    mounted() { this.api = initMessageScroller(this.el); this.api && this.api.refresh() },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
  // <.prompt_input>: Enter sends, Send/Stop state, auto-grow, paste and drop
  ShadcnPromptInput: {
    mounted() { this.api = initPromptInput(this.el); this.api && this.api.refresh() },
    updated() { this.api && this.api.refresh() },
    destroyed() { this.api && this.api.destroy() },
  },
}

// Any mounted package hook hands over the LiveSocket (toast action events use it).
Object.values(Hooks).forEach((hook) => {
  const mounted = hook.mounted
  hook.mounted = function () {
    if (!sonner.liveSocket) sonner.liveSocket = this.liveSocket
    return mounted.call(this)
  }
})

export { toast, showToast }
