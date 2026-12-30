defmodule ShadcnDaisyui.JS.OverlayEdgeBrowserTest do
  # What floats over the page (menus, dialogs, sheets) in headless Chrome with
  # the real theme CSS: light keeps shadcn's 10% ring, dark has an edge that
  # reads on a card, and a brand theme inherits or overrides it.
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

  @brands """
  [data-theme="acme"] { --primary: oklch(0.55 0.2 250); }
  [data-theme="acme-dark"] { color-scheme: dark; --background: oklch(0.145 0 0); --foreground: oklch(0.985 0 0); --card: oklch(0.205 0 0); --popover: oklch(0.205 0 0); --border-color: oklch(1 0 0 / 10%); }
  [data-theme="quiet-dark"] { --foreground: oklch(0.985 0 0); --card: oklch(0.205 0 0); --overlay-edge: oklch(1 0 0 / 5%); }
  """

  defp run_in_chrome(theme) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    page = ~s"""
    <!doctype html>
    <html data-theme="#{theme}">
    <head><meta charset="utf-8"><style>#{css} #{@brands}</style></head>
    <body>
    <ul class="dropdown-content menu"></ul>
    <div class="popover-panel"></div>
    <div class="command-menu-panel"></div>
    <div class="context-menu"></div>
    <div class="modal-box"></div>
    <dialog class="command-dialog"></dialog>
    <dialog class="sheet"></dialog>
    <dialog class="drawer-bottom"></dialog>
    <script type="module">
    const ctx = document.createElement("canvas").getContext("2d", { willReadFrequently: true })
    const paint = (color, under) => {
      ctx.clearRect(0, 0, 1, 1)
      if (under) { ctx.fillStyle = under; ctx.fillRect(0, 0, 1, 1) }
      ctx.fillStyle = color
      ctx.fillRect(0, 0, 1, 1)
      return [...ctx.getImageData(0, 0, 1, 1).data]
    }
    const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4 }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b) }
    const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05) }
    const token = (css) => { const d = document.createElement("div"); d.style.color = css; document.body.append(d); const c = getComputedStyle(d).color; d.remove(); return c }
    const card = token("var(--card)")
    const on = (color) => ratio(paint(color, card), paint(card))
    const ring = (sel) => on(getComputedStyle(document.querySelector(sel)).boxShadow.match(/^(.+?\\)) 0px 0px 0px 1px/)[1])
    const out = {
      rings: [".dropdown-content", ".popover-panel", ".command-menu-panel", ".context-menu", ".modal-box", ".command-dialog"].map(ring),
      sheet: on(getComputedStyle(document.querySelector("dialog.sheet")).borderInlineStartColor),
      drawer: on(getComputedStyle(document.querySelector("dialog.drawer-bottom")).borderTopColor),
      tenth: on(token("color-mix(in oklab, var(--foreground) 10%, transparent)")),
      border: on(token("var(--border-color)"))
    }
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

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn ->
        System.cmd(@node, [script, @chrome, file, Path.join(dir, "profile")])
      end)

    JSON.decode!(out)
  end

  test "light: the ring is the foreground at 10%, sheets and drawers keep the border colour" do
    for theme <- ["shadcn", "acme"] do
      r = run_in_chrome(theme)
      assert Enum.uniq(r["rings"]) == [r["tenth"]]
      assert r["sheet"] == r["border"]
      assert r["drawer"] == r["border"]
    end
  end

  test "dark: every floating surface has the same edge, about 2:1 on a card" do
    for theme <- ["shadcn-dark", "acme-dark"] do
      r = run_in_chrome(theme)
      assert [edge] = Enum.uniq(r["rings"] ++ [r["sheet"], r["drawer"]])
      assert edge >= 1.9, "#{theme}: edge on a card #{edge}"
      assert edge > r["tenth"]
    end
  end

  test "a brand's own edge wins" do
    r = run_in_chrome("quiet-dark")
    assert Enum.all?(r["rings"], &(&1 < r["tenth"]))
  end
end
