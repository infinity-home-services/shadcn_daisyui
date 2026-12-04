defmodule ShadcnDaisyui.JS.PageHeaderBrowserTest do
  # <.page_header>'s title row in headless Chrome with the real theme CSS (same
  # harness as the other *_browser_test files), at a phone's width (343px: a
  # 375px screen less its gutters) and a desktop's. The title is one line
  # whenever it fits and never truncates; on a phone a long title wraps and its
  # badge drops under it, so nothing runs past the screen.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components, only: [badge: 1]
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
    button { font: inherit; }
  }
  """

  @cases [
    {"phone-long", 343, "Christopher Montgomery-Wellington", true, false},
    {"phone-badge", 343, "Brand admin (development)", true, false},
    {"phone-word", 343, String.duplicate("Supercalifragilistic", 3), false, false},
    {"phone-short", 343, "People", true, false},
    {"desktop-long", 900, "Christopher Montgomery-Wellington", true, true}
  ]

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp header({id, width, title, badge?, actions?}) do
    assigns = %{id: id, width: width, title: title, badge?: badge?, actions?: actions?}

    render(~H"""
    <div id={"box-" <> @id} style={"width: #{@width}px"}>
      <.page_header id={@id}>
        {@title}
        <:badge :if={@badge?}><.badge>Active</.badge></:badge>
        <:actions :if={@actions?}><button>Edit</button><button>Archive</button></:actions>
      </.page_header>
    </div>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    ids = Enum.map(@cases, &elem(&1, 0))

    page = """
    <!doctype html>
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{@base}#{css}</style></head>
    <body>
    #{Enum.map_join(@cases, "\n", &header/1)}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    const r = {}
    try {
    await new Promise((res) => requestAnimationFrame(() => requestAnimationFrame(res)))
    for (const id of #{JSON.encode!(ids)}) {
      const box = document.getElementById("box-" + id)
      const title = box.querySelector(".page-header-title")
      const badge = box.querySelector(".page-header-badge")
      const row = box.querySelector(".page-header-row")
      const t = title.getBoundingClientRect()
      const lineHeight = parseFloat(getComputedStyle(title).lineHeight)
      r[id] = {
        // the row's own width (the pinned header bleeds into the gutters on purpose)
        overflows: row.scrollWidth > row.clientWidth || Math.max(t.right, badge ? badge.getBoundingClientRect().right : 0) > row.getBoundingClientRect().right + 0.5,
        lines: Math.round(t.height / lineHeight),
        badge: badge ? (badge.getBoundingClientRect().top >= t.bottom - 0.5 ? "under" : "beside") : null,
        truncated: getComputedStyle(title).textOverflow === "ellipsis",
      }
    }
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

  test "phones: a long title wraps, its badge drops under it, nothing overflows", %{r: r} do
    assert %{"overflows" => false, "badge" => "under", "truncated" => false, "lines" => lines} =
             r["phone-long"]

    assert lines >= 2
  end

  test "phones: a title that fits stays one line, its badge under it when both don't fit",
       %{r: r} do
    assert r["phone-badge"] == %{
             "overflows" => false,
             "lines" => 1,
             "badge" => "under",
             "truncated" => false
           }
  end

  test "phones: one word wider than the screen breaks instead of overflowing", %{r: r} do
    assert %{"overflows" => false, "truncated" => false} = r["phone-word"]
  end

  test "phones: a short title keeps its badge beside it", %{r: r} do
    assert %{"overflows" => false, "lines" => 1, "badge" => "beside"} = r["phone-short"]
  end

  test "desktop: the title is one line beside its badge, never truncated", %{r: r} do
    assert r["desktop-long"] == %{
             "overflows" => false,
             "lines" => 1,
             "badge" => "beside",
             "truncated" => false
           }
  end
end
