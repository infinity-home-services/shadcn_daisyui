defmodule ShadcnDaisyui.JS.DrawerDragBrowserTest do
  # A bottom drawer pulled down in headless Chrome, with the real JS and CSS:
  # it follows, closes on a flick or a long enough pull, settles back
  # otherwise, and leaves scrolling, sideways swipes and fields alone.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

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

  # Wait for a Chrome slot here, outside every test's timeout (see ChromeSlots).
  setup_all do: ShadcnDaisyui.ChromeSlots.reserve()

  @root Path.expand("../../..", __DIR__)
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.css")
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")

  @harness """
  const wait = (ms) => new Promise((r) => setTimeout(r, ms))
  const $ = (s) => document.querySelector(s)
  const d = $("#d")
  const box = $("#scrolls")
  const touch = (el, type, x, y) => {
    const t = new Touch({ identifier: 1, target: el, clientX: x, clientY: y })
    const over = type === "touchend" || type === "touchcancel"
    const e = new TouchEvent(type, { bubbles: true, cancelable: true, touches: over ? [] : [t], changedTouches: [t] })
    el.dispatchEvent(e)
    return e.defaultPrevented
  }
  // a pull in steps, each `ms` after the last; says whether it held the page's own scroll
  const pull = async (el, { dx = 0, dy = 0, steps = 5, ms = 20, hold = 0, end = "touchend" }) => {
    let held = false
    touch(el, "touchstart", 100, 300)
    for (let i = 1; i <= steps; i++) {
      await wait(ms)
      held = touch(el, "touchmove", 100 + (dx * i) / steps, 300 + (dy * i) / steps) || held
    }
    const top = d.getBoundingClientRect().top
    if (hold) await wait(hold)
    touch(el, end, 100 + dx, 300 + dy)
    return { held, top }
  }
  const settled = () => wait(450)
  const open = async () => { if (!d.open) d.showModal(); await settled(); return d.getBoundingClientRect().top }
  """

  defp run_in_chrome(script) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    page = ~s"""
    <!doctype html>
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{css}</style></head>
    <body>
    <dialog id="d" class="drawer-bottom">
      <button type="button" hidden data-on-close onclick="window.closes = (window.closes || 0) + 1"></button>
      <div class="drawer-handle"></div>
      <div class="drawer-header"><h3 id="title">Move goal</h3><input id="range" type="range"></div>
      <div class="drawer-body"><div>
        <div id="scrolls" style="height: 200px; overflow-y: auto"><div id="tall" style="height: 900px"></div></div>
      </div></div>
    </dialog>
    <div id="p" class="command-menu-panel" popover="auto" data-mode="drawer">
      <div class="command-menu-handle"></div><p id="words" style="height: 300px">Nothing here</p>
    </div>
    <script type="module">
    #{js}
    #{@harness}
    window.__result = JSON.stringify(await (async () => { #{script} })())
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

    JSON.decode!(out)
  end

  test "it follows the finger, and a flick or a long pull closes it as the person's close" do
    r =
      run_in_chrome("""
      const out = {}
      const rest = await open()
      const flick = await pull($("#title"), { dy: 80 })
      out.followed = Math.round(flick.top - rest)
      out.held = flick.held
      out.flick = d.open
      await settled()
      out.style = d.getAttribute("style") || ""
      await open()
      await pull($("#title"), { dy: d.offsetHeight / 2, hold: 150 })
      out.long = d.open
      await settled()
      out.closes = window.closes
      await open()
      await pull($("#title"), { dy: 120, steps: 1 }) // all a slow phone may send of a flick
      out.oneMove = d.open
      await settled()
      out.reopens = (await open()) === rest
      return out
      """)

    assert r["followed"] == 80
    assert r["held"]
    refute r["flick"]
    refute r["long"]
    assert r["closes"] == 2
    refute r["oneMove"]
    assert r["style"] == ""
    assert r["reopens"]
  end

  test "a short pull, one pushed back up or one interrupted settles back open" do
    r =
      run_in_chrome("""
      const rest = await open()
      const tries = [{ dy: 40, hold: 150 }, { dy: 200, end: "touchcancel" }]
      const out = []
      for (const t of tries) {
        await pull($("#title"), t)
        await settled()
        out.push([d.open, d.getBoundingClientRect().top === rest])
      }
      // down past the closing point, then flicked up
      touch($("#title"), "touchstart", 100, 300)
      for (const y of [400, 500, 460, 420]) { await wait(20); touch($("#title"), "touchmove", 100, y) }
      touch($("#title"), "touchend", 100, 420)
      await settled()
      out.push([d.open, d.getBoundingClientRect().top === rest])
      return out
      """)

    assert r == [[true, true], [true, true], [true, true]]
  end

  test "scrolling, sideways and upward swipes and a range field are left alone" do
    r =
      run_in_chrome("""
      const rest = await open()
      const out = {}
      const tried = async (name, el, how) => {
        const { held, top } = await pull(el, how)
        await settled()
        out[name] = [held, top - rest, d.open]
      }
      await tried("sideways", $("#title"), { dx: 80, dy: 20 })
      await tried("up", $("#title"), { dy: -80 })
      await tried("range", $("#range"), { dy: 80 })
      box.scrollTop = 100
      await tried("scrolled", $("#tall"), { dy: 80 })
      box.scrollTop = 0
      await pull($("#tall"), { dy: 80 })
      out.atTop = d.open
      return out
      """)

    for name <- ~w(sideways up range scrolled), do: assert(r[name] == [false, 0, true], name)
    refute r["atTop"]
  end

  test "a popover drawer closes the same way, and not while it's a dropdown" do
    r =
      run_in_chrome("""
      const p = $("#p")
      p.showPopover()
      await settled()
      await pull($("#words"), { dy: 80 })
      const flick = p.matches(":popover-open")
      await settled()
      p.setAttribute("data-mode", "popover")
      p.showPopover()
      await settled()
      const { held } = await pull($("#words"), { dy: 80 })
      return { flick, dropdown: p.matches(":popover-open"), held }
      """)

    assert r == %{"flick" => false, "dropdown" => true, "held" => false}
  end

  test "a mouse drags by the handle, and only by it" do
    r =
      run_in_chrome("""
      const at = (el, type, y) => el.dispatchEvent(new PointerEvent(type, { bubbles: true, cancelable: true, pointerType: "mouse", button: 0, clientX: 100, clientY: y }))
      const drag = async (el) => {
        at(el, "pointerdown", 300)
        for (const y of [320, 340, 360, 380]) { await wait(20); at(el, "pointermove", y) }
        at(el, "pointerup", 380)
        await settled()
        return d.open
      }
      await open()
      return { title: await drag($("#title")), handle: await drag($(".drawer-handle")) }
      """)

    assert r == %{"title" => true, "handle" => false}
  end
end
