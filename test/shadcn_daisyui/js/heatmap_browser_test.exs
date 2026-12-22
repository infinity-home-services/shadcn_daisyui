defmodule ShadcnDaisyui.JS.HeatmapBrowserTest do
  # <.chart> with type "heatmap" in headless Chrome, with the real theme CSS
  # and the real shadcn_daisyui/charts entry, under a strict
  # `script-src 'nonce-…'` policy (every CSP violation is recorded). One
  # heatmap mounts through ChartHooks with a stand-in hook that records
  # pushEvent; the rest start as in a dead view. Skipped when Node or
  # Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Chart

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
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui-charts.js")

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  @days ~w(Mon Tue Wed Thu Fri Sat Sun)
  @long ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  @hours for h <- 6..21,
             do:
               (cond do
                  h < 12 -> "#{h} AM"
                  h == 12 -> "12 PM"
                  true -> "#{h - 12} PM"
                end)

  # views by weekday and hour, 0-16, with zeros
  defp views(d, h), do: rem(d * 5 + h * 3, 17)

  defp config(color \\ nil) do
    %{
      type: "heatmap",
      data: %{
        labels: @hours,
        keys: Enum.map(6..21, &Integer.to_string/1),
        yLabels: @days,
        yTitles: @long,
        yKeys: Enum.map(@days, &String.downcase/1),
        datasets: [
          %{
            label: "Views",
            color: color,
            data: for(d <- 0..6, do: for(h <- 0..15, do: views(d, h)))
          }
        ]
      },
      options: %{scales: %{x: %{ticks: %{every: 3}}}}
    }
  end

  defp body do
    assigns = %{config: config(), other: config("chart-3")}

    render(~H"""
    <div class="card" style="width: 760px; padding: 24px">
      <.chart id="hm" label="Views by weekday and hour" config={@config} on_click="open_hour" />
    </div>
    <div class="card" style="width: 320px; padding: 24px">
      <.chart id="hm-phone" label="Views by weekday and hour" config={@config} />
    </div>
    <div class="card" style="width: 760px; padding: 24px">
      <.chart id="hm-other" label="Views" config={@other} />
    </div>
    <div class="card" style="width: 760px; padding: 24px">
      <.chart id="hm-flex" label="Views" config={@config} class="flex" canvas_class="h-56" />
    </div>
    <div data-theme="acme" class="card" style="width: 760px; padding: 24px">
      <.chart id="hm-brand" label="Views" config={@config} />
    </div>
    <div data-theme="shadcn-dark" style="background: var(--background); padding: 24px">
      <div class="card" style="width: 760px; padding: 24px">
        <.chart id="hm-dark" label="Views" config={@config} />
      </div>
    </div>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    charts = "file://" <> Path.join(@root, "priv/static/shadcn-daisyui-charts.js")

    page = """
    <!doctype html>
    <html data-theme="shadcn">
    <head>
    <meta charset="utf-8">
    <meta http-equiv="Content-Security-Policy" content="script-src 'nonce-t3st' file:; object-src 'none'; base-uri 'self'">
    <style>#{css}</style>
    <style>
    [data-theme="acme"] { --chart-1: #ff0000; }
    .sr-only { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border-width: 0; }
    body { font-family: system-ui, sans-serif; background: var(--background); color: var(--foreground); }
    figure { margin: 0; }
    /* an app's Tailwind utilities, in their layer */
    @layer utilities { .flex { display: flex; } .h-56 { height: 14rem; } }
    </style>
    </head>
    <body>
    #{body()}
    <script nonce="t3st">
    window.__violations = []
    document.addEventListener("securitypolicyviolation", (e) => window.__violations.push(e.effectiveDirective + " " + (e.sample || e.blockedURI)))
    </script>
    <script type="module" nonce="t3st">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    window.addEventListener("unhandledrejection", (e) => errors.push(String(e.reason)))
    const { initCharts, ChartHooks } = await import(#{inspect(charts)})
    const frames = () => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))
    const $ = (id) => document.getElementById(id)
    const r = {}

    const pushed = []
    const hook = { el: $("hm"), pushEvent: (e, p) => pushed.push(["pushEvent", e, p]), pushEventTo: (t, e, p) => pushed.push(["pushEventTo", t, e, p]) }
    ChartHooks.ShadcnChart.mounted.call(hook)
    initCharts()
    await frames()

    const px = document.createElement("canvas").getContext("2d", { willReadFrequently: true })
    const bytes = (css) => { px.clearRect(0, 0, 1, 1); px.fillStyle = css; px.fillRect(0, 0, 1, 1); return [...px.getImageData(0, 0, 1, 1).data] }
    const alpha = (css) => { const m = css.match(/\\/\\s*([\\d.]+)\\s*\\)$/) || css.match(/^rgba\\([^,]+,[^,]+,[^,]+,\\s*([\\d.]+)\\)$/); return m ? Number(m[1]) : 1 }
    const token = (el, v) => { const s = document.createElement("span"); s.style.color = `var(${v})`; el.appendChild(s); const c = getComputedStyle(s).color; s.remove(); return c }
    const cell = (id, x, y) => $(id).querySelector(`[data-cell][data-x="${x}"][data-y="${y}"]`)
    const bg = (el) => getComputedStyle(el).backgroundColor
    const byLevel = (id) => Object.fromEntries(["0", "1", "2", "3", "4"].map((l) => [l, bg($(id).querySelector(`[data-cell][data-level="${l}"]`))]))

    // ---- fills: the series token at its level's share, zero muted ------------------
    const fills = (id) => {
      const levels = byLevel(id)
      return {
        alphas: ["1", "2", "3", "4"].map((l) => alpha(levels[l])),
        top: bytes(levels["4"]),
        series: bytes(token($(id), "--chart-1")),
        zero: bytes(levels["0"]),
        muted: bytes(token($(id), "--muted")),
        hue: bytes(levels["4"].replace(/\\s*\\/\\s*[\\d.]+\\s*\\)$/, ")")),
        lowHue: bytes(levels["1"].replace(/\\s*\\/\\s*[\\d.]+\\s*\\)$/, ")")),
      }
    }
    r.light = fills("hm")
    r.dark = fills("hm-dark")
    r.brand = bytes(byLevel("hm-brand")["4"])
    r.other = { top: bytes(byLevel("hm-other")["4"]), chart3: bytes(token($("hm-other"), "--chart-3")) }
    r.legend = [...$("hm").querySelectorAll(".heatmap-legend .heatmap-cell")].map((c) => bytes(bg(c)))
    r.legendCells = ["0", "1", "2", "3", "4"].map((l) => bytes(byLevel("hm")[l]))

    // ---- layout: labels left of the cells, ticks centred on their columns ----------
    const box = $("hm-heatmap")
    const rect = (el) => el.getBoundingClientRect()
    const labels = [...box.querySelectorAll(".heatmap-label")]
    const ticks = [...box.querySelectorAll(".heatmap-tick")]
    const tickText = (t) => { const range = document.createRange(); range.selectNodeContents(t); return range.getBoundingClientRect() }
    r.layout = {
      labelsLeft: labels.slice(0, 7).every((l, y) => rect(l).right <= rect(cell("hm", 0, y)).left),
      labelsMiddle: labels.slice(0, 7).every((l, y) => Math.abs((rect(l).top + rect(l).bottom) / 2 - (rect(cell("hm", 0, y)).top + rect(cell("hm", 0, y)).bottom) / 2) <= 1),
      ticks: ticks.map((t) => t.textContent),
      tickCentred: [0, 3, 15].every((x) => Math.abs((tickText(ticks[x]).left + tickText(ticks[x]).right) / 2 - (rect(cell("hm", x, 0)).left + rect(cell("hm", x, 0)).right) / 2) <= 1),
      cell: [Math.round(rect(cell("hm", 0, 0)).width), Math.round(rect(cell("hm", 0, 0)).height)],
      gap: Math.round(rect(cell("hm", 1, 0)).left - rect(cell("hm", 0, 0)).right),
      fits: box.scrollWidth <= box.clientWidth,
    }

    // ---- keyboard: arrows move between cells, the tooltip shows, the region reads it
    const key = (w, k, opts = {}) => w.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true, cancelable: true, ...opts }))
    const tipOf = (id) => $(id).querySelector(".chart-tooltip")
    const read = (id) => {
      const tip = tipOf(id)
      const active = [...$(id).querySelectorAll("[data-cell][data-active]")].map((c) => [Number(c.dataset.x), Number(c.dataset.y)])
      return {
        open: !!tip && tip.matches(":popover-open"),
        title: tip ? tip.querySelector(".chart-tooltip-title")?.textContent : null,
        rows: tip ? [...tip.querySelectorAll(".chart-tooltip-row")].map((row) => [row.querySelector(".chart-tooltip-name").textContent, row.querySelector(".chart-tooltip-value").textContent]) : [],
        key: tip ? bytes(tip.querySelector(".chart-tooltip-key").style.getPropertyValue("--chart-key")) : null,
        status: $(id).querySelector("[data-slot=chart-status]").textContent,
        active,
      }
    }
    box.focus()
    key(box, "ArrowRight")
    key(box, "ArrowRight")
    key(box, "ArrowRight")
    key(box, "ArrowRight")
    key(box, "ArrowDown")
    await frames()
    r.keyboard = read("hm")
    r.keyboard.tabindex = box.getAttribute("tabindex")
    r.keyboard.role = box.getAttribute("role")
    r.keyboard.cellKey = bytes(bg(cell("hm", 3, 1)))
    const tipBox = rect(tipOf("hm"))
    const at = rect(cell("hm", 3, 1))
    r.keyboard.above = tipBox.bottom <= at.top && tipBox.left < (at.left + at.right) / 2 && tipBox.right > (at.left + at.right) / 2
    r.keyboard.topLayer = getComputedStyle(tipOf("hm")).position
    key(box, "End")
    r.end = read("hm").active
    key(box, "ArrowRight")
    r.edge = read("hm").active
    key(box, "Home")
    r.home = read("hm").active
    key(box, "End", { ctrlKey: true })
    r.last = read("hm").active
    key(box, "ArrowUp")
    key(box, "ArrowLeft")
    key(box, "Enter")
    key(box, " ")
    r.escape = { default: !key(box, "Escape") }
    await frames()
    Object.assign(r.escape, read("hm"))

    // ---- a phone: the grid scrolls sideways, the keys bring the cell into view ----
    const phone = $("hm-phone-heatmap")
    phone.focus()
    key(phone, "ArrowRight")
    key(phone, "End")
    await frames()
    const pc = rect(cell("hm-phone", 15, 0))
    const pb = rect(phone)
    r.phone = {
      scrolls: phone.scrollWidth > phone.clientWidth,
      scrolled: phone.scrollLeft > 0,
      inView: pc.left >= pb.left - 1 && pc.right <= pb.right + 1,
      cell: Math.round(rect(cell("hm-phone", 0, 0)).width),
      title: read("hm-phone").title,
    }
    // the tooltip follows the cell while the box scrolls
    phone.scrollLeft = 0
    phone.dispatchEvent(new Event("scroll"))
    await frames()
    const moved = rect(cell("hm-phone", 15, 0))
    const mt = rect(tipOf("hm-phone"))
    r.phone.follows = Math.abs((mt.left + mt.right) / 2 - (moved.left + moved.right) / 2) <= 1 || mt.left <= 8
    phone.blur()
    await frames()
    r.phone.blurred = read("hm-phone").open

    // ---- the right edge fades while more of the row is off to the right ------------
    const edge = (id) => Number(getComputedStyle($(id), "::after").opacity)
    const edgeBox = (id) => { const f = rect($(id)), b = rect($(`${id}-heatmap`)); const a = getComputedStyle($(id), "::after"); return { right: Math.round(f.right - parseFloat(a.right) - (f.right - b.right)), bottom: Math.round(f.bottom - parseFloat(a.bottom)) <= Math.round(b.bottom) + 3, events: a.pointerEvents } }
    phone.scrollLeft = 0
    await frames()
    r.fade = { start: edge("hm-phone"), box: edgeBox("hm-phone") }
    phone.scrollLeft = phone.scrollWidth
    await frames()
    r.fade.end = edge("hm-phone")
    phone.scrollLeft = 0
    await frames()
    // a heatmap with room for the whole row has none
    r.fade.wide = edge("hm")

    // ---- the row labels stay at the start while the cells scroll under them --------
    const label = (id, y) => $(`${id}-heatmap`).querySelectorAll(".heatmap-label")[y]
    const atPoint = (l) => { const b = rect(l); return document.elementFromPoint(b.left + 4, (b.top + b.bottom) / 2) }
    phone.scrollLeft = 0
    await frames()
    const restLeft = rect(label("hm-phone", 0)).left
    phone.scrollLeft = phone.scrollWidth
    phone.dispatchEvent(new Event("scroll"))
    await frames()
    const pin = { scrolled: phone.scrollLeft > 0, moved: Math.round(restLeft - rect(label("hm-phone", 0)).left), fill: getComputedStyle(label("hm-phone", 0)).backgroundColor, card: getComputedStyle($("hm-phone")).getPropertyValue("--card").trim() }
    // every day's label is on top of the cells scrolled under it (the ticks' empty
    // one is pinned too; in this browser its spot is under the box's scrollbar)
    const labels7 = [...$("hm-phone-heatmap").querySelectorAll(".heatmap-label")]
    pin.onTop = labels7.slice(0, 7).every((l) => atPoint(l) === l)
    pin.ticksPinned = getComputedStyle(labels7[7]).position === "sticky" && Math.round(rect(labels7[7]).left) === Math.round(rect(labels7[0]).left)
    // the keys bring a cell back beside the labels, never under them
    phone.focus()
    key(phone, "End")
    for (let i = 0; i < 12; i++) key(phone, "ArrowLeft")
    await frames()
    const active = phone.querySelector("[data-cell][data-active]")
    pin.keyCell = Number(active.dataset.x)
    pin.keyScrolled = phone.scrollLeft > 0
    pin.beside = rect(active).left - 3 >= rect(label("hm-phone", 0)).right - 0.5
    // stuck at the box's own edge: no strip where cells show past the labels
    pin.edge = Math.round(rect(label("hm-phone", 0)).left - rect(phone).left)
    // and its text inside the chart, which clips the box's padding: never cut off
    const textBox = (l) => { const range = document.createRange(); range.selectNodeContents(l); return range.getBoundingClientRect() }
    pin.textIn = [...phone.querySelectorAll(".heatmap-label")].slice(0, 7).every((l) => textBox(l).left >= rect($("hm-phone")).left - 0.5)
    phone.blur()
    phone.scrollLeft = 0
    await frames()
    // a heatmap with room for its whole row: the labels where they were
    pin.wideGap = Math.round(rect(cell("hm", 0, 0)).left - rect(label("hm", 0)).right)
    r.pin = pin

    // ---- the pointer: over a cell shows it, leaving hides it; a touch stays --------
    const pointer = (el, type, pointerType = "mouse") => el.dispatchEvent(new PointerEvent(type, { bubbles: type !== "pointerleave", pointerType }))
    pointer(cell("hm", 7, 2), "pointerover")
    r.hover = read("hm")
    pointer(cell("hm", 7, 2).parentElement, "pointerover")
    r.gap = read("hm").open
    pointer(box.querySelector(".heatmap-label"), "pointerover")
    r.overLabel = read("hm").open
    pointer(cell("hm", 2, 4), "pointerover")
    pointer(box, "pointerleave")
    r.left = read("hm").open
    pointer(cell("hm", 2, 4), "pointerover", "touch")
    pointer(box, "pointerleave", "touch")
    r.touch = read("hm").open
    pointer(document.body, "pointerdown", "touch")
    r.tapAway = read("hm").open

    // ---- clicks push %{id, key, series, index} and dispatch chart:click -----------
    const clicks = []
    document.addEventListener("chart:click", (e) => clicks.push(e.detail))
    cell("hm", 0, 6).click()
    cell("hm-phone", 0, 0).click()
    r.pushed = pushed
    r.clicks = clicks

    // ---- LiveView patches the cells: the active cell keeps the tooltip, new value --
    box.focus()
    key(box, "ArrowRight")
    const patched = cell("hm", 0, 0)
    patched.removeAttribute("data-active")
    patched.dataset.value = "99"
    patched.dataset.level = "4"
    ChartHooks.ShadcnChart.updated.call(hook)
    r.update = read("hm")

    // ---- reduced motion: no fill transition ------------------------------------------
    const rules = (list) => [...list].flatMap((rule) => (rule.cssRules ? [rule, ...rules(rule.cssRules)] : [rule]))
    const all = [...document.styleSheets].flatMap((s) => rules(s.cssRules))
    r.motion = {
      transition: getComputedStyle(cell("hm", 0, 0)).transitionDuration,
      reduced: all.some((rule) => rule.media && rule.media.mediaText.includes("prefers-reduced-motion") && [...rule.cssRules].some((x) => x.selectorText === ".heatmap-cell" && x.style.transition.startsWith("none"))),
    }

    // ---- the active cell's ring: on top of its neighbours, never clipped -----------
    const ringIn = (id, x, y) => {
      const c = rect(cell(id, x, y))
      const b = rect($(`${id}-heatmap`))
      return c.left - 3 >= b.left - 0.5 && c.right + 3 <= b.right + 0.5 && c.top - 3 >= b.top - 0.5 && c.bottom + 3 <= b.bottom + 0.5
    }
    const corners = (id, w) => {
      w.focus()
      const out = []
      key(w, "Home", { ctrlKey: true })
      out.push(ringIn(id, 0, 0))
      key(w, "End")
      out.push(ringIn(id, 15, 0))
      key(w, "End", { ctrlKey: true })
      out.push(ringIn(id, 15, 6))
      key(w, "Home")
      out.push(ringIn(id, 0, 6))
      return out
    }
    r.ring = { wide: corners("hm", box), phone: corners("hm-phone", phone) }
    box.focus()
    key(box, "Home", { ctrlKey: true })
    const lifted = box.querySelector("[data-cell][data-active]")
    r.ring.position = getComputedStyle(lifted).position
    r.ring.z = getComputedStyle(lifted).zIndex
    r.ring.isolation = getComputedStyle(box).isolation
    // the cell after it (later in the source) paints under it: its ring wins
    // where they overlap
    const next = lifted.nextElementSibling
    r.ring.over = getComputedStyle(next).position === "static" || getComputedStyle(next).zIndex === "auto"
    key(box, "Escape")

    // ---- a heatmap fills its chart, and a height can't cut off its rows -----------
    const flexBox = $("hm-flex-heatmap")
    const flexCard = $("hm-flex").parentElement
    const lastCell = rect(cell("hm-flex", 15, 0))
    r.fill = {
      figure: getComputedStyle($("hm-flex")).display,
      width: Math.round(rect(flexBox).width),
      card: Math.round(flexCard.clientWidth - 48 + 6),
      cellsReach: Math.round(rect(flexBox).right - 3 - lastCell.right),
      height: Math.round(rect(flexBox).height),
      clipped: flexBox.scrollHeight > flexBox.clientHeight,
      ticks: rect(flexBox.querySelector(".heatmap-ticks .heatmap-tick")).bottom <= rect(flexBox).bottom,
    }

    // ---- destroyed: the tooltip goes ---------------------------------------------------
    ChartHooks.ShadcnChart.destroyed.call(hook)
    r.destroyed = { tip: !!tipOf("hm") }

    window.__result = JSON.stringify({ errors, violations: window.__violations, r })
    </script>
    </body>
    </html>
    """

    dir = Path.join(System.tmp_dir!(), "sd-heatmap-#{System.unique_integer([:positive])}")
    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf(dir) end)
    file = Path.join(dir, "page.html")
    File.write!(file, page)

    script = Path.join(@root, "test/support/chrome_eval.mjs")
    profile = Path.join(dir, "profile")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn -> System.cmd(@node, [script, @chrome, file, profile]) end)

    JSON.decode!(out)
  end

  setup_all do
    %{"errors" => errors, "violations" => violations, "r" => r} = run_in_chrome()
    %{errors: errors, violations: violations, r: r}
  end

  test "no script errors and no CSP violations", %{errors: errors, violations: violations} do
    assert errors == []
    assert violations == []
  end

  test "cells take the series token at 25/50/75/100%, zero is muted", %{r: r} do
    for theme <- ["light", "dark"] do
      f = r[theme]
      assert f["alphas"] == [0.25, 0.5, 0.75, 1]
      assert f["top"] == f["series"]
      assert f["zero"] == f["muted"]
      # every level is the one hue
      assert f["lowHue"] == f["hue"]
    end

    # the dark tokens, not the light ones
    refute r["light"]["top"] == r["dark"]["top"]
  end

  test "a brand theme's token and a dataset's color token shade the cells", %{r: r} do
    assert r["brand"] == [255, 0, 0, 255]
    assert r["other"]["top"] == r["other"]["chart3"]
  end

  test "the legend's swatches are the cells' levels, 0 to 4", %{r: r} do
    assert r["legend"] == r["legendCells"]
  end

  test "labels sit left of their rows, ticks every 3 hours centred on their columns", %{r: r} do
    layout = r["layout"]
    assert layout["labelsLeft"]
    assert layout["labelsMiddle"]

    assert layout["ticks"] ==
             [
               "6 AM",
               "",
               "",
               "9 AM",
               "",
               "",
               "12 PM",
               "",
               "",
               "3 PM",
               "",
               "",
               "6 PM",
               "",
               "",
               "9 PM"
             ]

    assert layout["tickCentred"]
    # 2rem high cells, 2px apart; on a wide card the grid fits
    assert [_, 32] = layout["cell"]
    assert layout["gap"] == 2
    assert layout["fits"]
  end

  test "arrow keys move between cells: the kit's tooltip in the top layer, read aloud", %{r: r} do
    k = r["keyboard"]
    assert k["tabindex"] == "0"
    assert k["role"] == "application"
    assert k["open"]
    assert k["topLayer"] == "fixed"
    assert k["title"] == "Tuesday, 9 AM"
    assert k["rows"] == [["Views", Integer.to_string(views(1, 3))]]
    assert k["key"] == k["cellKey"]
    assert k["status"] == "Tuesday, 9 AM: Views #{views(1, 3)}"
    assert k["active"] == [[3, 1]]
    assert k["above"]

    # End and Home: the row's ends; Ctrl+End the last cell; the edges hold
    assert r["end"] == [[15, 1]]
    assert r["edge"] == [[15, 1]]
    assert r["home"] == [[0, 1]]
    assert r["last"] == [[15, 6]]

    # Escape hides it and clears the region, and doesn't reach a dialog around it
    assert r["escape"]["default"]
    assert r["escape"]["open"] == false
    assert r["escape"]["status"] == ""
    assert r["escape"]["active"] == []
  end

  test "Enter, Space and clicks push %{id, key, series, index}; dead views dispatch chart:click",
       %{r: r} do
    detail = %{"id" => "hm", "key" => "20", "series" => "sat", "index" => 14}
    click = %{"id" => "hm", "key" => "6", "series" => "sun", "index" => 0}

    assert r["pushed"] == [
             ["pushEvent", "open_hour", detail],
             ["pushEvent", "open_hour", detail],
             ["pushEvent", "open_hour", click]
           ]

    # a heatmap without on_click sends nothing to the server and carries no keys
    assert r["clicks"] == [click]
  end

  test "on a phone the grid scrolls sideways and the keys bring a cell into view", %{r: r} do
    p = r["phone"]
    assert p["scrolls"]
    assert p["scrolled"]
    assert p["inView"]
    # never narrower than 1.75rem
    assert p["cell"] in 28..30
    assert p["title"] == "Monday, 9 PM"
    assert p["follows"]
    assert p["blurred"] == false
  end

  test "on a phone the right edge fades while more of the row is off screen, over the grid only",
       %{r: r} do
    e = r["fade"]
    assert e["start"] == 1
    assert e["end"] == 0
    assert e["wide"] == 0
    # over the grid, not the legend under it, and never in a tap's way
    assert e["box"]["bottom"]
    assert e["box"]["events"] == "none"
  end

  test "on a phone the row labels stay at the start while the cells scroll under them", %{r: r} do
    p = r["pin"]
    assert p["scrolled"]
    # at most the box's 3px padding: the labels don't scroll away
    assert p["moved"] in 0..3
    assert p["onTop"]
    assert p["ticksPinned"]
    # the card's fill behind them, so the cells don't show through
    assert p["fill"] != "rgba(0, 0, 0, 0)"
    # a cell the keys reach stops beside them, its ring clear of them
    assert p["keyCell"] == 3
    assert p["keyScrolled"]
    assert p["beside"]
    assert p["edge"] == 0
    assert p["textIn"]
    # where the row fits, the labels sit as before: their 0.5rem gap is padding now
    assert p["wideGap"] == 0
  end

  test "the pointer: over a cell shows it, the gaps keep it, labels and leaving hide it; a touch stays",
       %{r: r} do
    assert r["hover"]["open"]
    assert r["hover"]["title"] == "Wednesday, 1 PM"
    assert r["hover"]["active"] == [[7, 2]]
    assert r["gap"] == true
    assert r["overLabel"] == false
    assert r["left"] == false
    assert r["touch"] == true
    assert r["tapAway"] == false
  end

  test "LiveView's patch keeps the active cell and its tooltip, with the new value", %{r: r} do
    assert r["update"]["open"]
    assert r["update"]["title"] == "Monday, 6 AM"
    assert r["update"]["rows"] == [["Views", "99"]]
    assert r["update"]["active"] == [[0, 0]]
  end

  test "fills move in 300ms, and not at all under reduced motion", %{r: r} do
    assert r["motion"]["transition"] == "0.3s"
    assert r["motion"]["reduced"]
  end

  test "the active cell's ring sits over its neighbours and inside the box at every edge",
       %{r: r} do
    ring = r["ring"]
    assert ring["wide"] == [true, true, true, true]
    # a phone, scrolled to the far end and back
    assert ring["phone"] == [true, true, true, true]
    assert ring["position"] == "relative"
    # over the pinned labels too (2)
    assert ring["z"] == "3"
    assert ring["over"]
    # the lift stays inside the heatmap: it never rises over the page's sticky bars
    assert ring["isolation"] == "isolate"
  end

  test "a heatmap fills its chart, in a flex row too; a canvas_class height doesn't apply",
       %{r: r} do
    fill = r["fill"]
    assert fill["figure"] == "flex"
    assert fill["width"] == fill["card"]
    assert fill["cellsReach"] == 0
    # as tall as its rows and ticks, not 14rem
    refute fill["height"] == 224
    refute fill["clipped"]
    assert fill["ticks"]
  end

  test "destroyed: the tooltip goes", %{r: r} do
    assert r["destroyed"] == %{"tip" => false}
  end
end
