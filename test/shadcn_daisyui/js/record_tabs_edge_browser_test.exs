defmodule ShadcnDaisyui.JS.RecordTabsEdgeBrowserTest do
  # <.record_tabs> as the last part of a <.page_header>'s <:below>, in headless
  # Chrome with the real theme CSS (same harness as the other *_browser_test
  # files): the tabs' line is the header's bottom edge, stuck or not, and a
  # header whose <:below> is something else keeps its own space and line.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Record
  import ShadcnDaisyui.CoreComponents, only: [page_header: 1]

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

  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; font: 14px/20px sans-serif; }
    button, input { font: inherit; } button { background: none; border: 0; padding: 0; }
    .tall { height: 2000px; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp page_body do
    assigns = %{}

    render(~H"""
    <main id="main" class="app-shell-main" style="height: 600px; overflow: auto">
      <div class="app-shell-page" data-wide>
        <.page_header id="record-header">
          Order #1042
          <:below>
            <.record_tabs id="tabs" tabs={[{"details", "Details"}, {"activity", "Activity", 3}]} active="activity">
              <:trailing><button id="switch" type="button">All</button></:trailing>
            </.record_tabs>
          </:below>
        </.page_header>
        <div class="tall"></div>
      </div>
    </main>
    <main id="main-list" class="app-shell-main" style="height: 600px; overflow: auto">
      <div class="app-shell-page" data-wide>
        <.page_header id="list-header">
          Orders
          <:below><div id="toolbar" style="height: 36px">Filters</div></:below>
        </.page_header>
        <div class="tall"></div>
      </div>
    </main>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    page = """
    <!doctype html>
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{@base}#{css}</style></head>
    <body style="width: 1200px">
    #{page_body()}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    const $ = (id) => document.getElementById(id)
    const r = {}
    try {
    const box = (el) => el.getBoundingClientRect()
    const edge = (headerId, belowId) => {
      const header = $(headerId), below = $(belowId), style = getComputedStyle(header)
      return {
        padding_bottom: style.paddingBottom,
        border_bottom: style.borderBottomWidth,
        gap: Math.round(box(header).bottom - box(below).bottom),
        full_width: Math.round(box(below).width) === Math.round(box(header).width),
      }
    }
    r.record = edge("record-header", "tabs-bar")
    $("record-header").toggleAttribute("data-stuck", true)
    r.record_stuck = edge("record-header", "tabs-bar")
    r.line = getComputedStyle($("tabs-bar")).borderBottomWidth
    r.tablist_line = getComputedStyle($("tabs")).borderBottomWidth
    r.switch_right = Math.round(box($("tabs-bar")).right - parseFloat(getComputedStyle($("tabs-bar")).paddingRight) - box($("switch")).right)
    r.list = edge("list-header", "toolbar")
    $("list-header").toggleAttribute("data-stuck", true)
    r.list_stuck = edge("list-header", "toolbar")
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
    profile = Path.join(dir, "profile")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn -> System.cmd(@node, [script, @chrome, file, profile]) end)

    JSON.decode!(out)
  end

  setup_all do
    %{"errors" => errors, "r" => r} = run_in_chrome()
    %{errors: errors, r: r}
  end

  test "no script errors", %{errors: errors} do
    assert errors == []
  end

  test "record tabs last in the header: their line is its bottom edge, edge to edge", %{r: r} do
    assert r["record"] == %{
             "padding_bottom" => "0px",
             "border_bottom" => "0px",
             "gap" => 0,
             "full_width" => true
           }
  end

  test "stuck, the header draws no second line under the tabs", %{r: r} do
    assert r["record_stuck"]["border_bottom"] == "0px"
    assert r["record_stuck"]["gap"] == 0
  end

  test "with a trailing part the line is the bar's, the switch at its right end", %{r: r} do
    assert r["line"] == "1px"
    assert r["tablist_line"] == "0px"
    assert r["switch_right"] == 0
  end

  test "a header whose below is something else keeps its space and its line", %{r: r} do
    assert r["list"]["padding_bottom"] == "8px"
    assert r["list"]["gap"] == 9
    assert r["list_stuck"]["border_bottom"] == "1px"
  end
end
