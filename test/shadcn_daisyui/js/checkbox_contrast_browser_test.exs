defmodule ShadcnDaisyui.JS.CheckboxContrastBrowserTest do
  # An empty checkbox or radio is nothing but its border, so the border keeps
  # 3:1 (WCAG 1.4.11) against the page, a card and a muted / hovered row, in
  # light and dark, on an <input> and on a drawn <span class="checkbox">.
  # Ticked, mixed and radio-checked boxes stay on --primary, and text fields
  # stay on --input. Headless Chrome with the real theme CSS.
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
  setup_all do: ShadcnDaisyui.ChromeSlots.reserve(__MODULE__)

  @root Path.expand("../../..", __DIR__)
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.css")

  # a light brand that only recolours its primary, a *-dark brand with a
  # lighter muted than the neutral one, and a brand that sets its own border
  @brands """
  [data-theme="brand"] { --primary: oklch(0.714 0.126 226.3); }
  [data-theme="brand-dark"] { color-scheme: dark; --background: oklch(0.145 0 0); --foreground: oklch(0.985 0 0); --card: oklch(0.205 0 0); --muted: oklch(0.3 0 0); --input: oklch(1 0 0 / 15%); }
  [data-theme="own"] { --control-border: oklch(0.5 0.1 230); }
  """

  # daisyUI (not loaded here) strips the native look, so the border draws
  @daisy_base "input:is(.checkbox, .radio) { appearance: none; }"

  defp run_in_chrome(theme) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    page = ~s"""
    <!doctype html>
    <html data-theme="#{theme}">
    <head><meta charset="utf-8"><style>#{@daisy_base} #{css} #{@brands}</style></head>
    <body>
    <input type="checkbox" class="checkbox" id="empty">
    <span class="checkbox" id="span"></span>
    <span class="checkbox" aria-checked="true" id="span-ticked"></span>
    <input type="radio" class="radio" id="radio">
    <input type="checkbox" class="checkbox" id="ticked" checked>
    <input type="checkbox" class="checkbox" id="mixed">
    <input type="radio" class="radio" id="radio-on" checked>
    <input class="input" id="field">
    <script type="module">
    document.getElementById("mixed").indeterminate = true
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
    const border = (id) => getComputedStyle(document.getElementById(id)).borderTopColor
    const surfaces = { background: token("var(--background)"), card: token("var(--card)"), muted: token("var(--muted)"), accent: token("var(--accent)") }
    const against = (id) => Object.fromEntries(Object.entries(surfaces).map(([k, s]) => [k, ratio(paint(border(id), s), paint(s))]))
    window.__result = JSON.stringify({
      empty: against("empty"),
      span: against("span"),
      radio: against("radio"),
      borders: Object.fromEntries(["empty", "span", "radio", "ticked", "mixed", "radio-on", "span-ticked", "field"].map((id) => [id, border(id)])),
      primary: token("var(--primary)"),
      input: token("var(--input)"),
      own: token("oklch(0.5 0.1 230)"),
      width: getComputedStyle(document.getElementById("span")).borderTopWidth
    })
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

  test "an empty checkbox or radio keeps 3:1 on the page, a card and a muted row, light and dark" do
    for theme <- ["shadcn", "shadcn-dark", "brand", "brand-dark"] do
      r = run_in_chrome(theme)
      assert r["width"] == "1px"

      for control <- ["empty", "span", "radio"], {surface, contrast} <- r[control] do
        assert contrast >= 3.0,
               "#{theme}: #{control} on #{surface} is #{Float.round(contrast, 2)}:1"
      end
    end
  end

  test "ticked, mixed and checked keep the primary and fields keep --input" do
    for theme <- ["shadcn", "shadcn-dark"] do
      r = run_in_chrome(theme)

      for id <- ["ticked", "mixed", "radio-on", "span-ticked"] do
        assert r["borders"][id] == r["primary"], "#{theme}: #{id} #{r["borders"][id]}"
      end

      assert r["borders"]["field"] == r["input"]
      refute r["borders"]["empty"] == r["input"]
    end
  end

  test "a brand's own border wins" do
    r = run_in_chrome("own")
    assert r["borders"]["empty"] == r["own"]
    assert r["borders"]["radio"] == r["own"]
  end
end
