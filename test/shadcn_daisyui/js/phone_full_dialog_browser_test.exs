defmodule ShadcnDaisyui.JS.PhoneFullDialogBrowserTest do
  # phone="full" on <.dialog> and <.sheet>, in headless Chrome in iframes 375px
  # and 1024px wide with the real theme CSS. On the phone it fills the screen and
  # its actions stay above an open keyboard (--visual-height, which the JS sets);
  # one without it, and every one on a wide screen, keeps its size.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Overlay, only: [dialog: 1, sheet: 1]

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

  @daisy """
  *, ::before, ::after { box-sizing: border-box; }
  body, h3, p { margin: 0; }
  @layer utilities {
    .modal { position: fixed; inset: 0; margin: 0; padding: 0; border: 0; width: 100%; height: 100%;
      max-width: none; max-height: none; display: grid; place-items: center; overflow: hidden; }
    .modal:not([open]) { display: none; }
    .modal-box { grid-area: 1 / 1; max-height: 100vh; width: calc(11 / 12 * 100%); max-width: 32rem;
      padding: 1.5rem; overflow-y: auto; }
    .modal-action { margin-top: 1.5rem; display: flex; justify-content: flex-end; }
    .btn { display: inline-flex; align-items: center; height: 2.25rem; }
  }
  """

  defp markup do
    assigns = %{}

    ~H"""
    <.dialog id="full" phone="full" class="[&_.modal-box]:max-w-md">
      <:title>New contact</:title>
      <div style="height: 200px">fields</div>
      <:actions><button class="btn">Add contact</button></:actions>
    </.dialog>
    <.dialog id="inside" phone="full">
      <:title>New company</:title>
      <form>
        <div style="height: 1200px">fields</div>
        <div class="modal-action"><button class="btn">Add company</button></div>
      </form>
    </.dialog>
    <.dialog id="window">
      <:title>Rename</:title>
      <div style="height: 60px">field</div>
      <:actions><button class="btn">Save</button></:actions>
    </.dialog>
    <.sheet id="sheet-full" phone="full">
      <:title>Schedule</:title>
      <div style="height: 1200px">fields</div>
      <:footer><button class="btn">Schedule</button></:footer>
    </.sheet>
    <.sheet id="panel">
      <:title>Filters</:title>
      <div>filters</div>
    </.sheet>
    """
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
  end

  setup_all do: %{r: run_in_chrome()}

  defp run_in_chrome do
    # a headless Chrome has a mouse; the theme asks for touch only under 500px high
    css =
      @root
      |> Path.join("priv/static/shadcn-daisyui.css")
      |> File.read!()
      |> String.replace("(pointer: coarse)", "(width > 0px)")

    frame =
      ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@daisy}#{css} * { transition: none !important; }</style></head><body>#{markup()}</body></html>)

    page = """
    <!doctype html>
    <html><head><meta charset="utf-8"></head>
    <body>
    <script type="text/plain" id="src">#{String.replace(frame, "</script", "<\\/script")}</script>
    <script type="module">
    const errors = []
    const out = {}
    try {
    for (const [width, height] of [[375, 800], [1024, 800], [932, 390]]) {
      const frame = document.createElement("iframe")
      frame.style.cssText = `width: ${width}px; height: ${height}px; border: 0`
      const loaded = new Promise((r) => { frame.onload = r })
      frame.srcdoc = document.getElementById("src").textContent
      document.body.append(frame)
      await loaded
      const d = frame.contentDocument
      const at = {}
      for (const id of ["full", "inside", "window", "sheet-full", "panel"]) {
        const dialog = d.getElementById(id)
        dialog.showModal()
        const box = dialog.querySelector(".modal-box") || dialog
        const body = dialog.querySelector(".dialog-body, .sheet-body")
        const button = dialog.querySelector(".modal-action .btn, .sheet-footer .btn")
        const close = dialog.querySelector(".dialog-close")
        const bottom = () => button && Math.round(button.getBoundingClientRect().bottom)
        const b = box.getBoundingClientRect()
        const r = { width: Math.round(b.width), height: Math.round(b.height), left: Math.round(b.left), top: Math.round(b.top), bottom: Math.round(b.bottom),
          scrolls: body.scrollHeight > body.clientHeight, button: bottom(),
          close: !!close && close.getBoundingClientRect().width > 0 }
        d.documentElement.style.setProperty("--visual-height", "450px")
        r.button_over_keyboard = bottom()
        // an iPhone that slid the page up 200px: the header and actions follow
        d.documentElement.style.setProperty("--visual-top", "200px")
        const title = dialog.querySelector("h3")
        r.slid = [Math.round(title.getBoundingClientRect().top), bottom()]
        d.documentElement.style.removeProperty("--visual-top")
        d.documentElement.style.removeProperty("--visual-height")
        dialog.close()
        at[id] = r
      }
      out[width] = at
      frame.remove()
    }
    } catch (e) { errors.push(String(e && e.stack || e)) }
    window.__result = JSON.stringify({ errors, ...out })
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
    profile = Path.join(dir, "profile")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn -> System.cmd(@node, [script, @chrome, file, profile]) end)

    JSON.decode!(out)
  end

  test "on a phone it fills the screen, whatever its width class", %{r: %{"375" => r}} do
    for id <- ~w(full inside sheet-full) do
      assert %{"width" => 375, "height" => 800, "left" => 0} = r[id], id
    end
  end

  test "its body always scrolls and its actions stay above an open keyboard", %{
    r: %{"375" => r}
  } do
    for id <- ~w(full inside sheet-full) do
      assert r[id]["scrolls"], id
      assert r[id]["button"] in 700..800, "#{id}: #{inspect(r[id])}"
      assert r[id]["button_over_keyboard"] in 380..450, "#{id}: #{inspect(r[id])}"
    end
  end

  test "when the page has slid up behind the keyboard, its title and actions are still in view",
       %{
         r: %{"375" => r}
       } do
    for id <- ~w(full inside sheet-full) do
      assert [title, button] = r[id]["slid"]
      assert title in 200..260 and button in 580..650, "#{id}: #{inspect(r[id]["slid"])}"
    end
  end

  test "on a phone a sheet comes up from the bottom, as tall as what's in it", %{r: r} do
    assert %{"width" => 375, "left" => 0, "bottom" => 800, "top" => top} = r["375"]["panel"]
    assert top > 500
    assert %{"width" => 932, "left" => 0, "bottom" => 390} = r["932"]["panel"]
  end

  test "on a phone on its side it fills the screen, and its actions scroll with the rest", %{
    r: %{"932" => r}
  } do
    for id <- ~w(full inside sheet-full) do
      assert %{"width" => 932, "height" => 390, "left" => 0} = r[id], id
    end

    assert r["inside"]["button"] > 390
    assert r["sheet-full"]["button"] > 390
    assert r["window"]["width"] < 600
  end

  test "a dialog gets a close button on a phone only", %{r: r} do
    assert r["375"]["full"]["close"]
    refute r["1024"]["full"]["close"]
    refute r["375"]["window"]["close"]
  end

  test "without it, and on a wide screen, nothing changes", %{r: r} do
    assert r["375"]["window"]["height"] < 300
    assert r["1024"]["panel"]["left"] == 1024 - 384
    assert r["1024"]["panel"]["height"] == 800
    assert r["1024"]["full"]["height"] < 400
    assert r["1024"]["full"]["width"] == r["1024"]["window"]["width"]
    assert r["1024"]["sheet-full"]["width"] == r["1024"]["panel"]["width"]
  end
end
