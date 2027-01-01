defmodule ShadcnDaisyui.JS.PhoneFitBrowserTest do
  # How a page fits a phone, in headless Chrome with the real theme CSS (same
  # harness as the other *_browser_test files), each width an iframe (its own
  # viewport, so the media queries apply): a phone's 375px and a desktop's
  # 1024px. A card's header wraps its actions under the title, the page
  # header keeps its actions on the title's line and its title to two lines,
  # record tabs keep their names beside a wide switch, fields are 16px, and a
  # card in the shell's page runs edge to edge while a number card stays a
  # tile. On a desktop each is as it was.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Record, only: [table_card: 1, record_tabs: 1]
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

  # Wait for a Chrome slot here, outside every test's timeout (see ChromeSlots).
  setup_all do: ShadcnDaisyui.ChromeSlots.reserve()

  @root Path.expand("../../..", __DIR__)
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.css")

  @widths [375, 1024]

  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; font: 14px/20px sans-serif; }
    button { font: inherit; } h1, h2, h3, p { margin: 0; }
  }
  /* a page that stacks a card's header (its tabs under the title) */
  #stacked .table-card-header { flex-direction: column; }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp page do
    assigns = %{rows: [%{id: 1, name: "Error: Network request failed"}]}

    render(~H"""
    <div class="app-shell-main">
      <.page_header id="header">
        Sales Representative with a fairly long profile name for a phone
        <:badge><span id="badge" class="badge">Active</span></:badge>
        <:actions>
          <button class="btn btn-sm">Retire</button><button class="btn btn-sm btn-primary">Save</button>
        </:actions>
      </.page_header>
      <.record_tabs id="tabs" tabs={[{"details", "Details"}, {"activity", "Activity", 12}]} active="activity">
        <:trailing>
          <span id="switch" style="display: block; width: 16rem; overflow: hidden; white-space: nowrap">
            Highlights and everything else
          </span>
        </:trailing>
      </.record_tabs>
      <input id="field" type="text" class="input" />
      <.table_card id="issues" title="Issues" description="Most events first. Each opens its own page." rows={@rows}>
        <:actions>
          <button class="btn btn-sm">Open</button><button class="btn btn-sm">Show all kinds</button><button class="btn btn-sm">View all</button>
        </:actions>
        <:col :let={r} label="Issue">{r.name}</:col>
      </.table_card>
      <.table_card
        id="stacked"
        title="Planner"
        description="One line."
        rows={@rows}
      >
        <:actions><button class="btn btn-sm">Open</button></:actions>
        <:col :let={r} label="Issue">{r.name}</:col>
      </.table_card>
      <div id="tile" class="card number-card"><div class="number-card-body">6</div></div>
    </div>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    frame =
      ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head><body>#{page()}</body></html>)

    page = """
    <!doctype html>
    <html><head><meta charset="utf-8"></head>
    <body>
    <script type="text/plain" id="src">#{String.replace(frame, "</script", "<\\/script")}</script>
    <script type="module">
    const errors = []
    const out = []
    try {
    for (const width of #{JSON.encode!(@widths)}) {
      const frame = document.createElement("iframe")
      frame.style.cssText = `width: ${width}px; height: 900px; border: 0`
      const loaded = new Promise((r) => { frame.onload = r })
      frame.srcdoc = document.getElementById("src").textContent
      document.body.append(frame)
      await loaded
      const d = frame.contentDocument
      const rect = (sel) => d.querySelector(sel).getBoundingClientRect()
      const style = (sel) => frame.contentWindow.getComputedStyle(d.querySelector(sel))
      const title = rect("#header .page-header-title")
      const card = d.querySelector("#issues")
      // the pinned header before the page scrolls, and once it has
      const header = () => ["#header", "#header .page-header-title", "#badge", "#field"]
        .map(rect).map((b) => [b.top, b.width, b.height])
      const at_top = header()
      d.querySelector("#header").toggleAttribute("data-stuck", true)
      const scrolled = header()
      d.querySelector("#header").toggleAttribute("data-stuck", false)
      out.push({
        at_top,
        scrolled,
        width: frame.contentWindow.innerWidth,
        header_actions_on_title_line: Math.abs(rect("#header .page-header-actions").top - title.top) < 2,
        header_title_lines: Math.round(title.height / parseFloat(style("#header .page-header-title").lineHeight)),
        card_actions_under_title: rect("#issues .table-card-actions").top >= rect("#issues .table-card-heading").bottom - 0.5,
        card_heading_width: Math.round(rect("#issues .table-card-heading").width),
        card_overflows: card.scrollWidth > card.clientWidth,
        tabs_truncated: [...d.querySelectorAll("#tabs .record-tab-label")].some((l) => l.scrollWidth > l.clientWidth),
        field_font: style("#field").fontSize,
        card_left: Math.round(card.getBoundingClientRect().left),
        card_right: Math.round(frame.contentWindow.innerWidth - card.getBoundingClientRect().right),
        card_radius: style("#issues").borderTopLeftRadius,
        tile_radius: style("#tile").borderTopLeftRadius,
        // the title block's height past its own text (title, then description)
        stacked_heading_gap: Math.round(rect("#stacked .table-card-heading").bottom - rect("#stacked .table-card-heading > p").bottom),
      })
      frame.remove()
    }
    } catch (e) { errors.push(String(e && e.stack || e)) }
    window.__result = JSON.stringify({ errors, out })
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

  test "a phone fits; a desktop is as it was" do
    assert %{"errors" => [], "out" => [phone, desktop]} = run_in_chrome()
    assert phone["width"] == 375
    assert desktop["width"] == 1024

    # the page header: actions on the title's line, the title two lines at most
    assert phone["header_actions_on_title_line"], inspect(phone)
    assert phone["header_title_lines"] <= 2, inspect(phone)
    assert desktop["header_title_lines"] == 1, inspect(desktop)

    # scrolling changes nothing's size or place: the title, its badge, what's under the header
    for r <- [phone, desktop], do: assert(r["scrolled"] == r["at_top"], inspect(r))

    # a card's header: the actions move under the title rather than squeeze it
    assert phone["card_actions_under_title"], inspect(phone)
    refute phone["card_overflows"], inspect(phone)
    refute desktop["card_actions_under_title"], inspect(desktop)

    # a header a page turns into a column keeps its title's own height (the
    # title's 14rem is a width, never a height)
    for r <- [phone, desktop], do: assert(r["stacked_heading_gap"] <= 1, inspect(r))

    # record tabs keep their names beside a switch wider than the room left
    refute phone["tabs_truncated"], inspect(phone)

    # fields: 16px on a phone (no zoom on focus), 14px on a desktop
    assert phone["field_font"] == "16px"
    assert desktop["field_font"] == "14px"

    # a card runs edge to edge on a phone; a number card stays a tile
    assert phone["card_left"] == 0 and phone["card_right"] == 0, inspect(phone)
    assert phone["card_radius"] == "0px"
    refute phone["tile_radius"] == "0px"
    refute desktop["card_radius"] == "0px"
    assert desktop["card_left"] > 0
  end
end
