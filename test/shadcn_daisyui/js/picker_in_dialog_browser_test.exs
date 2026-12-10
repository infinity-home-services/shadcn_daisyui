defmodule ShadcnDaisyui.JS.PickerInDialogBrowserTest do
  # Pickers and menus inside a <.dialog>, in headless Chrome with the real
  # theme CSS and JS (same harness as the other *_browser_test files; a few
  # lines stand in for daisyUI's .modal / .modal-box and the Tailwind
  # utilities the markup uses). The dialog's box scrolls (overflow-y: auto),
  # so an absolutely positioned list used to make it scroll instead of
  # hanging over its edge. Now the select's, combobox's and date picker's
  # panels, and a dropdown menu's content inside a dialog, open in the top
  # layer: past the box's edge, on top, the box not scrolling, as wide as the
  # trigger (select), below it or above it near the window's bottom, inside
  # the window near its edge. They follow the trigger as the box scrolls,
  # stay open through a patch and close with their dialog. Esc closes the
  # list and not the dialog, with focus on the trigger or (Safari doesn't
  # focus a clicked button) outside it.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components, only: [select: 1, combobox: 1, date_picker: 1]
  import ShadcnDaisyui.Components.Overlay, only: [dialog: 1, dropdown_menu: 1]

  @chrome [
            System.get_env("CHROME"),
            "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
            "/Applications/Chromium.app/Contents/MacOS/Chromium",
            System.find_executable("google-chrome"),
            System.find_executable("google-chrome-stable"),
            System.find_executable("chromium"),
            System.find_executable("chromium-browser")
          ]
          |> Enum.find(&(&1 && File.exists?(&1)))

  @node System.find_executable("node")

  @moduletag :browser
  if !(@chrome && @node), do: @moduletag(skip: "needs node and Chrome/Chromium (set CHROME)")

  @root Path.expand("../../..", __DIR__)
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.css")
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")

  # after the theme, as an app's utilities may be: the theme's top-layer
  # rule still wins over .absolute, .mt-1 and .w-full
  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; padding: 24px; font: 14px/20px sans-serif; }
    button { font: inherit; background: none; border: 0; padding: 0; }
    [hidden] { display: none !important; }
    .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
    .btn { display: inline-flex; align-items: center; height: 2.25rem; padding-inline: 1rem; }
    .combo-item { display: flex; align-items: center; gap: 0.5rem; width: 100%; height: 2rem; padding-inline: 0.5rem; }
    dialog.modal { padding: 0; border: 0; max-width: none; max-height: none; background: transparent; }
    dialog.modal[open] { display: grid; place-items: center; position: fixed; inset: 0; width: 100%; height: 100%; margin: 0; }
    .modal-box { width: 32rem; max-height: calc(100vh - 5em); overflow-y: auto; padding: 24px; }
    .modal-backdrop { display: none; }
    .dropdown { position: relative; display: inline-block; }
    .dropdown-content { position: absolute; }
    .dropdown:not(:focus-within) .dropdown-content { display: none; }
    /* daisyUI: an open dropdown's trigger takes no pointer events */
    .dropdown:focus-within > [tabindex]:first-child { pointer-events: none; }
  }
  @layer utilities {
    .absolute { position: absolute; } .relative { position: relative; } .hidden { display: none; }
    .w-full { width: 100%; } .w-60 { width: 15rem; } .w-56 { width: 14rem; } .mt-1 { margin-top: 0.25rem; } .mt-2 { margin-top: 0.5rem; }
    .p-1 { padding: 0.25rem; } .p-3 { padding: 0.75rem; } .max-h-60 { max-height: 15rem; } .max-h-72 { max-height: 18rem; } .overflow-auto { overflow: auto; }
  }
  """

  @boards ~w(Installs Service Sales Warranty Inspections Commercial)

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp boards(values) do
    assigns = %{boards: @boards, values: values}

    render(~H"""
    <.select id="boards" name="token[boards]" value={@values} multiple full_width placeholder="Choose boards">
      <:option :for={b <- @boards} value={b}>{b}</:option>
    </.select>
    """)
  end

  defp body do
    assigns = %{boards: @boards, boards_html: boards([])}

    render(~H"""
    <.dialog id="token">
      <:title>New token</:title>
      <:description>Choose what the token may do and which boards it can reach.</:description>
      <form id="token-form" style="display: grid; gap: 16px">
        <input name="token[name]" style="height: 36px" />
        <.select id="scopes" name="token[scopes]" multiple full_width placeholder="Choose permissions">
          <:option value="read">Read jobs</:option>
          <:option value="write">Create and edit jobs</:option>
          <:option value="invoices">Read invoices</:option>
        </.select>
        {Phoenix.HTML.raw(@boards_html)}
        <.combobox id="owner" name="token[owner]" full_width placeholder="Owner">
          <:option :for={b <- @boards} value={b}>{b} team</:option>
        </.combobox>
      </form>
      <:actions>
        <.dropdown_menu id="more" align="end" class="w-56" trigger_class="btn">
          <:trigger>More</:trigger>
          <:item>Duplicate</:item>
          <:item>Copy id</:item>
          <:item>Archive</:item>
          <:item>Delete</:item>
        </.dropdown_menu>
      </:actions>
    </.dialog>
    <.dialog id="tall">
      <:title>Tall</:title>
      <div style="height: 300px"></div>
      <.select id="mid" name="mid" full_width placeholder="Pick">
        <:option :for={b <- @boards} value={b}>{b}</:option>
      </.select>
      <.dropdown_menu id="row-menu" align="end" class="w-56" trigger_class="btn">
        <:trigger>⋯</:trigger>
        <:item>Rename</:item>
        <:item>Delete</:item>
      </.dropdown_menu>
      <div style="height: 900px"></div>
    </.dialog>
    <div style="position: fixed; bottom: 16px; left: 24px; width: 240px">
      <.select id="low" name="low" full_width placeholder="Pick">
        <:option :for={b <- @boards} value={b}>{b}</:option>
      </.select>
    </div>
    <div style="position: fixed; top: 24px; right: 16px; width: 160px">
      <.date_picker id="due" name="due" value={~D[2026-10-04]} full_width />
    </div>
    """)
  end

  setup_all do
    %{r: run_in_chrome()}
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    page = """
    <!doctype html>
    <html data-theme="shadcn" lang="en-US">
    <head><meta charset="utf-8"><style>#{css} #{@base}</style></head>
    <body>
    #{body()}
    <template id="tpl-boards">#{boards(~w(Sales Inspections))}</template>
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    window.addEventListener("unhandledrejection", (e) => errors.push(String(e.reason)))
    #{js}
    const frames = () => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))
    const $ = (id) => document.getElementById(id)
    const hooks = {}
    for (const el of document.querySelectorAll("[phx-hook]")) {
      const hook = Object.assign(Object.create(Hooks[el.getAttribute("phx-hook")]), { el, pushEvent: () => Promise.resolve({}) })
      hook.mounted()
      hooks[el.id] = hook
    }
    const morph = (from, to) => {
      if (from.nodeType === 3) { if (from.data !== to.data) from.data = to.data; return }
      for (const a of [...from.attributes]) if (!to.hasAttribute(a.name)) from.removeAttribute(a.name)
      for (const a of [...to.attributes]) if (from.getAttribute(a.name) !== a.value) from.setAttribute(a.name, a.value)
      if (from.getAttribute("phx-update") === "ignore") return
      // whitespace between tags doesn't count (morphdom matches elements)
      const kids = (n) => [...n.childNodes].filter((c) => c.nodeType === 1 || (c.nodeType === 3 && c.data.trim()))
      const fc = kids(from), tc = kids(to)
      if (fc.length !== tc.length || fc.some((n, i) => n.nodeType !== tc[i].nodeType || n.nodeName !== tc[i].nodeName)) {
        from.replaceChildren(...tc.map((n) => n.cloneNode(true)))
        return
      }
      fc.forEach((n, i) => morph(n, tc[i]))
    }
    const click = (el) => el.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, detail: 1 }))
    const esc = (el) => { const e = new KeyboardEvent("keydown", { key: "Escape", bubbles: true, cancelable: true }); el.dispatchEvent(e); return e.defaultPrevented }
    const box = (el) => el.getBoundingClientRect()
    const trig = (id) => $(id).querySelector("[data-select-trigger], [data-combobox-trigger], [data-datepicker-trigger]")
    const panel = (id) => $(id).querySelector("[data-select-panel], [data-combobox-panel], [data-datepicker-panel]")
    const isOpen = (p) => p.matches(":popover-open") && getComputedStyle(p).display !== "none"
    const mbox = (id) => $(id).querySelector(".modal-box")
    // the whole panel is inside the window and on top: its corners take a click
    const shows = (p) => {
      const r = box(p)
      const vw = document.documentElement.clientWidth
      const vh = document.documentElement.clientHeight
      const at = (x, y) => { const el = document.elementFromPoint(x, y); return !!el && p.contains(el) }
      const corners = [[r.left + 6, r.top + 6], [r.right - 6, r.top + 6], [r.left + 6, r.bottom - 6], [r.right - 6, r.bottom - 6]]
      return r.left >= 8 && r.top >= 0 && r.right <= vw - 8 && r.bottom <= vh && corners.every(([x, y]) => at(x, y))
    }
    const r = {}
    try {
    await document.fonts.ready
    $("token").showModal()
    await frames()

    // the second select (Keystone's "which boards"): hangs over the box's edge
    const b = mbox("token")
    click(trig("boards"))
    await frames()
    const pb = panel("boards")
    r.boards = {
      open: isOpen(pb),
      expanded: trig("boards").getAttribute("aria-expanded"),
      inDialog: $("token").contains(pb),
      boxScrolls: b.scrollHeight > b.clientHeight,
      pastBox: Math.round(box(pb).bottom - box(b).bottom),
      shows: shows(pb),
      gap: Math.round(box(pb).top - box(trig("boards")).bottom),
      widthDelta: Math.round(box(pb).width - box(trig("boards")).width),
      startDelta: Math.round(box(pb).left - box(trig("boards")).left),
      placement: pb.dataset.placement,
    }
    // multiple: toggling keeps it open and posts the values
    const opt = (id, v) => $(id).querySelector('[data-value="' + v + '"]')
    click(opt("boards", "Sales"))
    click(opt("boards", "Inspections"))
    await frames()
    r.toggle = {
      open: isOpen(pb),
      values: [...$("boards").querySelectorAll("input[data-select-value]")].map((i) => i.value),
    }
    // a patch (a phx-change round trip) keeps it open and in place
    const top0 = box(pb).top
    morph($("boards"), $("tpl-boards").content.firstElementChild)
    hooks.boards.updated()
    await frames()
    r.patch = { open: isOpen(pb), same: Math.round(box(pb).top - top0), popover: pb.getAttribute("popover") }
    // Esc on the trigger closes the list, not the dialog (preventDefault stops
    // the dialog's own Esc)
    trig("boards").focus()
    r.escTrigger = { prevented: esc(trig("boards")), open: isOpen(pb), dialog: $("token").open, focus: document.activeElement === trig("boards") }
    // focus outside the picker (Safari doesn't focus a clicked button): Esc
    // still closes the list first
    click(trig("boards"))
    document.activeElement.blur()
    await frames()
    const wasOpen = isOpen(pb)
    r.escOutside = { wasOpen, prevented: esc(document.body), open: isOpen(pb), focus: document.activeElement === trig("boards") }
    // with nothing open, Esc is the dialog's again
    r.escFree = { prevented: esc(document.body) }
    // a click elsewhere in the dialog closes it
    click(trig("boards"))
    await frames()
    click(mbox("token").querySelector("h3"))
    r.outside = { open: isOpen(pb), dialog: $("token").open }

    // the combobox: filtering keeps it under the trigger
    click(trig("owner"))
    await frames()
    const pc = panel("owner")
    const search = $("owner").querySelector("[data-combobox-search]")
    search.value = "sa"
    search.dispatchEvent(new Event("input", { bubbles: true }))
    await frames()
    r.combobox = {
      open: isOpen(pc),
      boxScrolls: b.scrollHeight > b.clientHeight,
      gap: Math.round(box(pc).top - box(trig("owner")).bottom),
      shows: shows(pc),
      rows: [...$("owner").querySelectorAll(".combo-item[data-value]")].filter((el) => el.offsetParent).length,
    }
    esc(search)

    // a dropdown menu in the dialog: its content floats too, end-aligned
    const dd = $("more")
    const ddTrigger = dd.firstElementChild
    const content = dd.querySelector(".dropdown-content")
    ddTrigger.focus()
    await frames()
    // the trigger's hover transition ends after it opened (a first click
    // with the pointer coming from elsewhere): the menu stays open
    ddTrigger.dispatchEvent(new Event("transitionend", { bubbles: true }))
    await frames()
    r.dropdown = {
      open: content.matches(":popover-open"),
      boxScrolls: b.scrollHeight > b.clientHeight,
      gap: Math.round(box(content).top - box(ddTrigger).bottom),
      endDelta: Math.round(box(content).right - box(ddTrigger).right),
      shows: shows(content),
    }
    r.dropdownEsc = { prevented: esc(ddTrigger), open: content.matches(":popover-open"), dialog: $("token").open }
    ddTrigger.focus()
    await frames()
    const ddWasOpen = content.matches(":popover-open")
    ddTrigger.blur()
    r.dropdownBlur = { wasOpen: ddWasOpen, open: content.matches(":popover-open") }

    // closing the dialog closes an open list in it
    click(trig("scopes"))
    await frames()
    const ps = panel("scopes")
    const scopesOpen = isOpen(ps)
    $("token").close()
    await frames()
    r.dialogClose = { wasOpen: scopesOpen, open: ps.matches(":popover-open"), expanded: trig("scopes").getAttribute("aria-expanded") }

    // a tall dialog: the list follows its trigger as the box scrolls
    $("tall").showModal()
    await frames()
    const tb = $("tall").querySelector(".dialog-body")
    click(trig("mid"))
    await frames()
    const pm = panel("mid")
    const before = box(pm).top
    tb.scrollTop = 40
    tb.dispatchEvent(new Event("scroll"))
    await frames()
    r.follow = {
      open: isOpen(pm),
      moved: Math.round(before - box(pm).top),
      gap: Math.round(box(pm).top - box(trig("mid")).bottom),
    }
    // scrolled out of view: closed
    tb.scrollTop = 900
    tb.dispatchEvent(new Event("scroll"))
    await frames()
    r.scrolledAway = { open: isOpen(pm) }
    // a ⋯ menu in the scrolling body: open through a transition and a small
    // scroll, closed once its trigger scrolls out of the body
    tb.scrollTop = 0
    tb.dispatchEvent(new Event("scroll"))
    await frames()
    const rm = $("row-menu"), rmTrigger = rm.firstElementChild, rmContent = rm.querySelector(".dropdown-content")
    rmTrigger.focus()
    await frames()
    rmTrigger.dispatchEvent(new Event("transitionend", { bubbles: true }))
    await frames()
    const rmOpen = rmContent.matches(":popover-open")
    const rmBefore = box(rmContent).top
    tb.scrollTop = 40
    tb.dispatchEvent(new Event("scroll"))
    await frames()
    r.rowMenu = { open: rmOpen, still: rmContent.matches(":popover-open"), moved: Math.round(rmBefore - box(rmContent).top) }
    tb.scrollTop = 1200
    tb.dispatchEvent(new Event("scroll"))
    await frames()
    r.rowMenu.scrolledAway = rmContent.matches(":popover-open")
    $("tall").close()
    await frames()

    // near the window's bottom: above the trigger
    click(trig("low"))
    await frames()
    const pl = panel("low")
    r.low = { open: isOpen(pl), placement: pl.dataset.placement, gap: Math.round(box(trig("low")).top - box(pl).bottom), shows: shows(pl) }
    esc(trig("low"))

    // near the window's right edge: the date picker's panel (wider than its
    // trigger) ends with the trigger, inside the window
    click(trig("due"))
    await frames()
    const pd = panel("due")
    r.edge = { open: isOpen(pd), endDelta: Math.round(box(pd).right - box(trig("due")).right), shows: shows(pd), gap: Math.round(box(pd).top - box(trig("due")).bottom) }
    } catch (e) { errors.push(String(e && e.stack || e)) }
    window.__result = JSON.stringify({ errors, r })
    </script>
    </body>
    </html>
    """

    dir = Path.join(System.tmp_dir!(), "sd-js-#{System.unique_integer([:positive])}")
    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf(dir) end)
    file = Path.join(dir, "page.html")
    File.write!(file, page)
    script = Path.join(@root, "test/support/chrome_eval.mjs")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn ->
        System.cmd(@node, [script, @chrome, file, Path.join(dir, "profile")])
      end)

    result = JSON.decode!(out)
    assert result["errors"] == []
    result["r"]
  end

  test "a select's list in a dialog hangs over the box's edge instead of scrolling it", %{r: r} do
    b = r["boards"]
    msg = inspect(b, pretty: true)
    assert b["open"] and b["expanded"] == "true", msg
    assert b["inDialog"], msg
    refute b["boxScrolls"], msg
    assert b["pastBox"] > 0, msg
    assert b["shows"], msg
    assert b["gap"] == 4 and b["placement"] == "bottom", msg
    assert b["widthDelta"] == 0 and b["startDelta"] == 0, msg
  end

  test "multiple stays open while toggling, and a patch keeps it open in place", %{r: r} do
    assert r["toggle"] == %{"open" => true, "values" => ["Sales", "Inspections"]}
    assert r["patch"] == %{"open" => true, "same" => 0, "popover" => "manual"}
  end

  test "Esc closes the list and not the dialog; a click elsewhere closes it", %{r: r} do
    assert r["escTrigger"] == %{
             "prevented" => true,
             "open" => false,
             "dialog" => true,
             "focus" => true
           }

    assert r["escOutside"] == %{
             "wasOpen" => true,
             "prevented" => true,
             "open" => false,
             "focus" => true
           }

    assert r["escFree"] == %{"prevented" => false}
    assert r["outside"] == %{"open" => false, "dialog" => true}
  end

  test "a combobox's list floats too and stays under its trigger while filtering", %{r: r} do
    c = r["combobox"]
    assert c["open"] and not c["boxScrolls"] and c["shows"], inspect(c)
    assert c["gap"] == 4 and c["rows"] == 1, inspect(c)
  end

  test "a dropdown menu's content in a dialog floats, end-aligned; Esc and blur close it",
       %{r: r} do
    d = r["dropdown"]
    assert d["open"] and not d["boxScrolls"] and d["shows"], inspect(d)
    assert d["gap"] == 4 and d["endDelta"] == 0, inspect(d)
    assert r["dropdownEsc"] == %{"prevented" => true, "open" => false, "dialog" => true}
    assert r["dropdownBlur"] == %{"wasOpen" => true, "open" => false}
  end

  test "closing the dialog closes its open list", %{r: r} do
    assert r["dialogClose"] == %{"wasOpen" => true, "open" => false, "expanded" => "false"}
  end

  test "the list follows its trigger as the dialog scrolls, and closes once it's gone",
       %{r: r} do
    assert r["follow"] == %{"open" => true, "moved" => 40, "gap" => 4}
    assert r["scrolledAway"] == %{"open" => false}
  end

  test "a dropdown menu in a scrolling dialog body stays open, follows, and closes once gone",
       %{r: r} do
    assert r["rowMenu"] == %{
             "open" => true,
             "still" => true,
             "moved" => 40,
             "scrolledAway" => false
           }
  end

  test "near the window's bottom it opens above; near its right edge it stays inside", %{r: r} do
    assert r["low"] == %{"open" => true, "placement" => "top", "gap" => 4, "shows" => true}
    e = r["edge"]
    assert e["open"] and e["shows"] and e["endDelta"] == 0 and e["gap"] == 4, inspect(e)
  end
end
