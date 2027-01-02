defmodule ShadcnDaisyui.JS.PanelLeavingBrowserTest do
  # A panel that closes where the browser takes it off the screen at once
  # (Safari: no CSS `overlay`), in headless Chrome with the real JS and CSS: a
  # copy slides away in its place. Chrome is told it lacks `overlay` too.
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
  const copies = () => [...document.querySelectorAll("[data-leaving]")]
  """

  defp run_in_chrome(script) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    page = ~s"""
    <!doctype html>
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{css}</style></head>
    <body>
    <button id="behind" style="position: fixed; top: 0; left: 0; width: 100%; height: 60px" onclick="window.hits = (window.hits || 0) + 1">Behind</button>
    <div id="host"><dialog id="d" class="drawer-bottom"><form><input id="name" name="name"><select id="pick"><option>a</option><option>b</option></select></form>
      <div id="scrolls" style="height: 200px; overflow-y: auto"><div style="height: 900px"></div></div></dialog></div>
    <dialog id="s" class="sheet"><p style="height: 200px">Filters</p></dialog>
    <div id="p" class="command-menu-panel" popover="auto" data-mode="drawer"><p style="height: 300px">Places</p></div>
    <script>
    // as Safari: no `overlay`, so a closed panel is off the screen at once
    const supports = CSS.supports.bind(CSS)
    CSS.supports = (...a) => (a[0] === "overlay" ? false : supports(...a))
    </script>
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

  test "a copy of the panel, as it was, slides away in its place and is gone after" do
    r =
      run_in_chrome("""
      const d = $("#d")
      d.showModal()
      $("#name").value = "Pat"
      $("#pick").value = "b"
      $("#scrolls").scrollTop = 120
      await wait(400)
      const open = d.getBoundingClientRect().top
      d.close()
      await 0
      const [c] = copies()
      const slide = c.getAnimations().find((a) => a.animationName === "panel-leave")
      slide.pause()
      slide.currentTime = 0
      const out = {
        top: c.getBoundingClientRect().top === open,
        onTop: c.matches(":popover-open"),
        hidden: getComputedStyle(d).display,
        scroll: c.lastElementChild.scrollTop,
        fields: [c.querySelector("input").value, c.querySelector("select").value],
        names: c.querySelectorAll("[id], [name]").length,
        inert: c.inert,
        focus: c.contains(document.activeElement),
      }
      slide.currentTime = 299
      out.slid = Math.round(c.getBoundingClientRect().top) > innerHeight - 20
      await wait(400)
      out.after = [copies().length, d.hasAttribute("data-left")]
      return out
      """)

    assert r == %{
             "top" => true,
             "onTop" => true,
             "hidden" => "none",
             "scroll" => 120,
             "fields" => ["Pat", "b"],
             "names" => 0,
             "inert" => true,
             "focus" => false,
             "slid" => true,
             "after" => [0, false]
           }
  end

  test "a popover drawer and a sheet too, and one opened again drops its copy" do
    r =
      run_in_chrome("""
      const out = {}
      const p = $("#p")
      p.showPopover()
      await wait(350)
      p.hidePopover()
      await new Promise(requestAnimationFrame)
      await wait(30)
      out.popover = copies().map((c) => c.matches(":popover-open"))
      p.showPopover()
      out.again = [copies().length, getComputedStyle(p).display]
      p.hidePopover()
      await wait(400)
      $("#s").showModal()
      await wait(350)
      $("#s").close()
      await 0
      out.sheet = copies().length
      $("#s").showModal()
      await 0
      out.sheetAgain = [copies().length, getComputedStyle($("#s")).display]
      return out
      """)

    assert r == %{
             "popover" => [true],
             "again" => [0, "flex"],
             "sheet" => 1,
             "sheetAgain" => [0, "flex"]
           }
  end
end
