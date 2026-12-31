defmodule ShadcnDaisyui.JS.CardEdgeBrowserTest do
  # A card's edge in headless Chrome with the real theme CSS: none in light,
  # one that reads on the page in dark, a quieter one inside a card or a
  # dialog, and a brand theme inherits or overrides it.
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
  [data-theme="quiet-dark"] { --background: oklch(0.145 0 0); --foreground: oklch(0.985 0 0); --card: oklch(0.205 0 0); --card-edge: oklch(1 0 0 / 5%); }
  """

  defp run_in_chrome(theme) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    page = ~s"""
    <!doctype html>
    <html data-theme="#{theme}">
    <head><meta charset="utf-8"><style>#{css} #{@brands}</style></head>
    <body>
    <div class="card" id="card"><div class="card" id="nested"></div></div>
    <dialog open><div class="card" id="in-dialog"></div></dialog>
    <div class="stats" id="stats"></div>
    <div class="empty-state" data-variant="card" id="empty"></div>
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
    const page = token("var(--background)")
    const on = (color) => ratio(paint(color, page), paint(page))
    const style = (id) => getComputedStyle(document.getElementById(id))
    const ring = (id) => on(style(id).boxShadow.match(/^(.+?\\)) 0px 0px 0px 1px/)[1])
    const out = {
      card: ring("card"),
      nested: ring("nested"),
      in_dialog: ring("in-dialog"),
      borders: ["stats", "empty"].map((id) => on(style(id).borderTopColor)),
      border: on(token("var(--border-color)")),
      floating: on(token("var(--overlay-edge)"))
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

  test "light: no ring, and the bordered surfaces keep the border colour" do
    for theme <- ["shadcn", "acme"] do
      r = run_in_chrome(theme)
      assert [r["card"], r["nested"], r["in_dialog"]] == [1, 1, 1]
      assert Enum.uniq(r["borders"]) == [r["border"]]
    end
  end

  test "dark: a card's edge reads on the page, and is quieter inside a card or a dialog" do
    for theme <- ["shadcn-dark", "acme-dark"] do
      r = run_in_chrome(theme)
      assert r["card"] >= 1.3, "#{theme}: edge on the page #{r["card"]}"
      assert r["card"] < r["floating"]
      assert Enum.uniq(r["borders"]) == [r["card"]]
      assert r["nested"] == r["border"]
      assert r["in_dialog"] == r["border"]
      assert r["border"] < r["card"]
    end
  end

  test "a brand's own edge wins" do
    r = run_in_chrome("quiet-dark")
    assert r["card"] < 1.3
  end
end
