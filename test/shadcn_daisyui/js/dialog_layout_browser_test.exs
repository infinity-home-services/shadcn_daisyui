defmodule ShadcnDaisyui.JS.DialogLayoutBrowserTest do
  # <.dialog> and <.alert_dialog> heights in headless Chrome (1280x900) with
  # the real theme CSS and shadcn-daisyui.js. A few lines stand in for
  # daisyUI's .modal / .modal-box / .modal-action, in `utilities` before the
  # theme as in an app (the theme wins ties). A tall dialog keeps a 32px
  # margin above and below it, its header and footer stay put while only the
  # body scrolls, and the 1px lines show only while content is under them. A
  # short dialog lays out exactly as the old single-box markup did.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Overlay, only: [dialog: 1, alert_dialog: 1]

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

  # daisyUI v5's modal rules (the parts that size and place the box) and the
  # Tailwind utilities the markup uses
  @daisy """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; }
    body { margin: 0; font: 14px/20px sans-serif; }
    h2, h3, p { margin: 0; }
    button { font: inherit; border: 0; padding: 0; }
  }
  @layer utilities {
    .modal { position: fixed; inset: 0; margin: 0; padding: 0; border: 0; width: 100%; height: 100%;
      max-width: none; max-height: none; display: grid; place-items: center; overflow: hidden; background: transparent; }
    .modal:not([open]) { display: none; }
    .modal-box { grid-area: 1 / 1; max-height: 100vh; width: calc(11 / 12 * 100%); max-width: 32rem;
      padding: 1.5rem; overflow-y: auto; overscroll-behavior: contain; }
    .modal-backdrop { grid-area: 1 / 1; align-self: stretch; justify-self: stretch; color: transparent; z-index: -1; }
    .modal-action { margin-top: 1.5rem; display: flex; justify-content: flex-end; gap: 0.5rem; }
    .btn { display: inline-flex; align-items: center; height: 2.25rem; padding-inline: 1rem; }
    :where(.space-y-2 > :not(:last-child)) { margin-block-end: 0.5rem; }
    .flex { display: flex; } .gap-3 { gap: 0.75rem; }
    .text-lg { font-size: 18px; line-height: 28px; } .text-sm { font-size: 14px; line-height: 20px; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp markup do
    assigns = %{rows: 1..60}

    render(~H"""
    <.dialog id="tall">
      <:title>Manage labels</:title>
      <:description>Rename, recolour or remove labels.</:description>
      <div :for={i <- @rows} style="height: 36px">Label {i}</div>
      <:actions><button class="btn">Done</button></:actions>
    </.dialog>
    <.dialog id="new">
      <:title>Are you absolutely sure?</:title>
      <:description>This action cannot be undone.</:description>
      <div style="height: 40px">body one</div>
      <div style="height: 20px">body two</div>
      <:actions><button class="btn">Cancel</button><button class="btn">Delete</button></:actions>
    </.dialog>
    <.dialog id="new-bare">
      <:title>No body</:title>
      <:description>Only a header and buttons.</:description>
      <:actions><button class="btn">OK</button></:actions>
    </.dialog>
    <.alert_dialog id="alert">
      <:title>Remove 60 labels?</:title>
      <:description>Tasks keep their other labels.</:description>
      <div :for={i <- @rows} style="height: 36px">Label {i}</div>
      <:action variant="destructive">Remove</:action>
    </.alert_dialog>
    """)
  end

  # the old <.dialog> markup: one box, the whole of it scrolling
  @old """
  <dialog id="old" class="modal"><div class="modal-box space-y-2">
    <h3 class="text-lg font-semibold">Are you absolutely sure?</h3>
    <p class="text-sm text-muted-foreground">This action cannot be undone.</p>
    <div style="height: 40px">body one</div>
    <div style="height: 20px">body two</div>
    <div class="modal-action"><div class="flex gap-3"><button class="btn">Cancel</button><button class="btn">Delete</button></div></div>
  </div></dialog>
  <dialog id="old-bare" class="modal"><div class="modal-box space-y-2">
    <h3 class="text-lg font-semibold">No body</h3>
    <p class="text-sm text-muted-foreground">Only a header and buttons.</p>
    <div class="modal-action"><div class="flex gap-3"><button class="btn">OK</button></div></div>
  </div></dialog>
  """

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
    #{markup()}
    #{@old}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    #{js}
    const wait = (ms) => new Promise((r) => setTimeout(r, ms))
    const frames = () => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))
    const settle = async () => { await frames(); await wait(400) }
    const $ = (id) => document.getElementById(id)
    const rect = (el) => el.getBoundingClientRect()
    const edges = (d) => [d.hasAttribute("data-scroll-top"), d.hasAttribute("data-scroll-bottom")]
    const lines = (body) => {
      const cs = getComputedStyle(body)
      return [cs.borderTopColor !== "rgba(0, 0, 0, 0)", cs.borderBottomColor !== "rgba(0, 0, 0, 0)"]
    }
    const out = {}
    try {
    await document.fonts.ready

    // a tall dialog: a margin above and below, header and footer pinned
    const tall = $("tall"), box = tall.querySelector(".modal-box"), body = tall.querySelector(".dialog-body")
    const header = tall.querySelector(".dialog-header"), footer = tall.querySelector(".dialog-footer")
    tall.dispatchEvent(new CustomEvent("shadcn:show-modal", { bubbles: true }))
    await settle()
    const b = rect(box)
    out.tall = {
      open: tall.open,
      top: Math.round(b.top),
      bottom: Math.round(innerHeight - b.bottom),
      bodyScrolls: body.scrollHeight > body.clientHeight,
      boxScrolls: box.scrollHeight > box.clientHeight,
      headerTop: Math.round(rect(header).top - b.top),
      footerBottom: Math.round(b.bottom - rect(footer).bottom),
      // the bottom line to the button, and the button to the box's edge
      aboveButton: Math.round(rect(footer.querySelector("button")).top - rect(body).bottom),
      belowButton: Math.round(b.bottom - rect(footer.querySelector("button")).bottom),
      atTop: [edges(tall), lines(body)],
    }
    body.scrollTop = 300
    await settle()
    out.tall.middle = [edges(tall), lines(body)]
    out.tall.headerStill = Math.round(rect(header).top - b.top)
    out.tall.footerStill = Math.round(b.bottom - rect(footer).bottom)
    body.scrollTop = body.scrollHeight
    await settle()
    out.tall.atEnd = [edges(tall), lines(body)]
    tall.close()
    await settle()

    // short dialogs: every piece where the old single box put it
    const layout = (id) => {
      const d = $(id)
      d.showModal()
      const bx = rect(d.querySelector(".modal-box"))
      const at = (el) => { const r = rect(el); return [Math.round(r.top - bx.top), Math.round(r.left - bx.left), Math.round(r.width)] }
      const pieces = [...d.querySelectorAll(".modal-box :is(h3, p, [style*=height], button)")].map(at)
      const res = { height: Math.round(bx.height), width: Math.round(bx.width), pieces, edges: edges(d) }
      d.close()
      return res
    }
    out.short = { old: layout("old"), new: layout("new") }
    out.bare = { old: layout("old-bare"), new: layout("new-bare") }

    // a tall alert dialog: the same margin, title and buttons on screen
    const alert = $("alert"), abox = alert.querySelector(".modal-box"), abody = alert.querySelector(".alert-dialog-body")
    alert.showModal()
    await settle()
    const ab = rect(abox)
    out.alert = {
      top: Math.round(ab.top),
      bottom: Math.round(innerHeight - ab.bottom),
      bodyScrolls: abody.scrollHeight > abody.clientHeight,
      boxScrolls: abox.scrollHeight > abox.clientHeight,
      titleTop: Math.round(rect(alert.querySelector(".alert-dialog-title")).top - ab.top),
      footerBottom: Math.round(ab.bottom - rect(alert.querySelector(".alert-dialog-footer")).bottom),
      atTop: edges(alert),
    }
    abody.scrollTop = 200
    await settle()
    out.alert.middle = [edges(alert), lines(abody)]
    alert.close()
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

  test "a tall dialog keeps 32px above and below it; only its body scrolls", %{r: r} do
    t = r["tall"]
    assert t["open"]
    assert t["top"] == 32 and t["bottom"] == 32, inspect(t)
    assert t["bodyScrolls"] and not t["boxScrolls"], inspect(t)
    # the header at the box's top edge, the footer at its bottom edge, scrolled or not
    assert t["headerTop"] == 0 and t["footerBottom"] == 0, inspect(t)
    # as much space under the buttons as between the line and them
    assert t["aboveButton"] == 12 and t["belowButton"] == 12, inspect(t)
    assert t["headerStill"] == 0 and t["footerStill"] == 0, inspect(t)
  end

  test "a tall dialog's lines show only while content is under the header or footer",
       %{r: r} do
    t = r["tall"]
    assert t["atTop"] == [[false, true], [false, true]]
    assert t["middle"] == [[true, true], [true, true]]
    assert t["atEnd"] == [[true, false], [true, false]]
  end

  test "a short dialog lays out as the old single box did, 12px shorter under the buttons",
       %{r: r} do
    for {name, d} <- [{"short", r["short"]}, {"bare", r["bare"]}] do
      assert d["new"]["pieces"] == d["old"]["pieces"], name
      assert d["new"]["width"] == d["old"]["width"], name
      assert d["new"]["height"] == d["old"]["height"] - 12, name
    end

    assert r["short"]["new"]["edges"] == [false, false]
  end

  test "a tall alert dialog keeps the margin; title and buttons stay on screen", %{r: r} do
    a = r["alert"]
    assert a["top"] == 32 and a["bottom"] == 32, inspect(a)
    assert a["bodyScrolls"] and not a["boxScrolls"], inspect(a)
    assert a["titleTop"] == 24 and a["footerBottom"] == 24, inspect(a)
    assert a["atTop"] == [false, true]
    assert a["middle"] == [[true, true], [true, true]]
  end
end
