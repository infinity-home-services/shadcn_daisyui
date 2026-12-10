defmodule ShadcnDaisyui.JS.DialogMenuBrowserTest do
  # A <.dropdown_menu> in a <.dialog>'s scrolling body, clicked with a real
  # mouse in headless Chrome (chrome_eval.mjs's __cdpClick) with the real
  # theme CSS and JS. daisyUI's dropdown rules are stubbed in `utilities`
  # before the theme, as in an app: the content hides while focus isn't
  # inside, and an open dropdown's trigger takes no pointer events. The menu
  # opens on the first click and stays open; pressing an item moves focus to
  # the menu (not <body>), so the item's click runs, and close_on_select then
  # closes it.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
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

  # Wait for a Chrome slot here, outside every test's timeout (see ChromeSlots).
  setup_all do: ShadcnDaisyui.ChromeSlots.reserve()

  @root Path.expand("../../..", __DIR__)
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.css")

  # daisyUI v5's modal and dropdown rules (the parts that matter here), in
  # `utilities` before the theme as in an app, and the utilities the markup uses
  @daisy """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; }
    body { margin: 0; font: 14px/20px sans-serif; }
    h3, p, ul { margin: 0; padding: 0; }
    button { font: inherit; border: 0; padding: 0; background: none; }
  }
  @layer utilities {
    .modal { position: fixed; inset: 0; margin: 0; padding: 0; border: 0; width: 100%; height: 100%;
      max-width: none; max-height: none; display: grid; place-items: center; overflow: hidden; background: transparent; }
    .modal:not([open]) { display: none; }
    .modal-box { grid-area: 1 / 1; max-height: 100vh; width: calc(11 / 12 * 100%); max-width: 32rem;
      padding: 1.5rem; overflow-y: auto; }
    .modal-backdrop { grid-area: 1 / 1; align-self: stretch; justify-self: stretch; z-index: -1; }
    .modal-action { margin-top: 1.5rem; display: flex; justify-content: flex-end; }
    .dropdown { position: relative; display: inline-block; }
    .dropdown .dropdown-content { position: absolute; }
    .dropdown:not(details, .dropdown-open, .dropdown-hover:hover, :focus-within) .dropdown-content {
      display: none; opacity: 0; scale: 95%; }
    .dropdown .dropdown-content { transition-property: opacity, scale, display;
      transition-behavior: allow-discrete; transition-duration: 0.2s; }
    .dropdown:is(.dropdown-open, :not(.dropdown-hover):focus, :focus-within) > [tabindex]:first-child { pointer-events: none; }
    .menu { display: flex; flex-direction: column; width: 12rem; }
    .menu li > * { display: block; padding: 6px 8px; cursor: pointer; }
    .btn { display: inline-flex; align-items: center; justify-content: center; height: 2rem; min-width: 2rem;
      transition: background-color 0.15s; }
    .btn:hover { background-color: #eee; }
    .space-y-2 > :not(:last-child) { margin-block-end: 0.5rem; }
    .flex { display: flex; } .gap-3 { gap: 0.75rem; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp markup do
    assigns = %{rows: 1..30}

    render(~H"""
    <.dialog id="labels">
      <:title>Manage labels</:title>
      <:description>Rename or remove labels.</:description>
      <div :for={i <- @rows} style="display: flex; justify-content: space-between; height: 40px">
        <span>Label {i}</span>
        <.dropdown_menu
          id={"row-#{i}"}
          align="end"
          trigger_class="btn"
          chevron={false}
          aria-label={"Actions for Label #{i}"}
          close_on_select={i != 4}
        >
          <:trigger>⋯</:trigger>
          <:item id={"row-#{i}-edit"} phx-click="edit_label" phx-value-id={i}>Edit</:item>
          <:item id={"row-#{i}-remove"} variant="destructive">Remove</:item>
        </.dropdown_menu>
      </div>
      <:actions><button class="btn">Done</button></:actions>
    </.dialog>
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
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{@daisy} #{css}</style></head>
    <body>
    <button id="elsewhere" style="position: fixed; left: 4px; top: 4px">elsewhere</button>
    #{markup()}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    #{js}
    const wait = (ms) => new Promise((r) => setTimeout(r, ms))
    const $ = (id) => document.getElementById(id)
    const center = (el) => { const r = el.getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2 } }
    const realClick = async (el) => {
      await new Promise((r) => { window.__cdpClicked = r; __cdpClick(JSON.stringify(center(el))) })
      await wait(300)   // transitions (the trigger's hover, the menu's fade) end
    }
    const clicked = []
    document.addEventListener("click", (e) => {
      const item = e.target instanceof Element && e.target.closest("[id$=-edit], [id$=-remove]")
      clicked.push(item ? item.id : "other:" + (e.target.className || e.target.tagName))
    })
    const isOpen = (i) => $("row-" + i).querySelector(".dropdown-content").matches(":popover-open")
    const shows = (i) => getComputedStyle($("row-" + i).querySelector(".dropdown-content")).display !== "none"
    const out = {}
    try {
    // the pointer comes from elsewhere, then a first click on a row's ⋯
    await realClick($("elsewhere"))
    $("labels").showModal()
    await wait(400)
    const body = $("labels").querySelector(".dialog-body")
    body.scrollTop = 40
    await wait(100)
    await realClick($("row-3").firstElementChild)
    out.opened = { open: isOpen(3), shows: shows(3) }

    // choosing Edit runs its click, then close_on_select closes the menu
    clicked.length = 0
    await realClick($("row-3-edit"))
    out.chose = { clicked: [...clicked], open: isOpen(3), shows: shows(3), dialog: $("labels").open }

    // without close_on_select the click runs and the menu stays, as outside a dialog
    await realClick($("row-4").firstElementChild)
    clicked.length = 0
    await realClick($("row-4-edit"))
    out.plain = { clicked: [...clicked], open: isOpen(4), shows: shows(4) }

    // a click outside the menu (on the dialog's title) closes it
    await realClick($("labels").querySelector("h3"))
    out.outside = { open: isOpen(4), shows: shows(4), dialog: $("labels").open }
    } catch (e) { errors.push(String(e && e.stack || e)) }

    out.errors = errors
    window.__result = JSON.stringify(out)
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

  test "no errors", %{r: r} do
    assert r["errors"] == []
  end

  test "a first click on a row's ⋯ opens its menu and it stays open", %{r: r} do
    assert r["opened"] == %{"open" => true, "shows" => true}
  end

  test "choosing an item runs its click, then close_on_select closes the menu", %{r: r} do
    assert r["chose"] == %{
             "clicked" => ["row-3-edit"],
             "open" => false,
             "shows" => false,
             "dialog" => true
           }
  end

  test "without close_on_select the item's click runs and the menu stays open", %{r: r} do
    assert r["plain"] == %{"clicked" => ["row-4-edit"], "open" => true, "shows" => true}
    assert r["outside"] == %{"open" => false, "shows" => false, "dialog" => true}
  end
end
