defmodule ShadcnDaisyui.JS.DataTableLastColumnBrowserTest do
  # <.data_table>'s rightmost column shown is right-aligned at every width, in
  # headless Chrome with the real theme CSS (same harness as the other
  # *_browser_test files): header, cells and the sort arrow's side, for a last
  # column that always shows and for one hidden below sm, md, lg and xl. Each
  # width is an iframe (its own viewport); which column is rightmost is read
  # from the page, not from the component's data-end.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.DataTable, only: [data_table: 1]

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

  # one inside each range, and both sides of every breakpoint
  @widths [375, 639, 640, 700, 767, 768, 900, 1023, 1024, 1100, 1279, 1280, 1400]

  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; font: 14px/20px sans-serif; }
    button { font: inherit; background: none; border: 0; padding: 0; }
    .table { width: 100%; border-collapse: collapse; }
    .table :where(th, td) { padding: 0.75rem 1rem; vertical-align: middle; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp tables do
    assigns = %{rows: [%{id: 1, name: "Pat Lee"}], last: [nil, "sm", "md", "lg", "xl"]}

    render(~H"""
    <.data_table :for={bp <- @last} id={"last-#{bp || "always"}"} rows={@rows}>
      <:col :let={r} label="Name" sort="name">{r.name}</:col>
      <:col label="Total" sort="total">$10</:col>
      <:col label="Updated" sort="updated" hide_below={bp}>Today</:col>
    </.data_table>
    <.data_table id="one-per-width" rows={@rows}>
      <:col :let={r} label="Name" sort="name">{r.name}</:col>
      <:col label="Total" sort="total">$10</:col>
      <:col label="Status" sort="status" hide_below="sm">Paid</:col>
      <:col label="Placed" sort="placed" hide_below="md">Monday</:col>
      <:col label="Owner" sort="owner" hide_below="lg">Sam Ortiz</:col>
      <:col label="Updated" sort="updated" hide_below="xl">Today</:col>
    </.data_table>
    <.data_table id="lg-then-sm" rows={@rows}>
      <:col :let={r} label="Name" sort="name">{r.name}</:col>
      <:col label="Owner" sort="owner" hide_below="lg">Sam Ortiz</:col>
      <:col label="Status" sort="status" hide_below="sm">Paid</:col>
    </.data_table>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    frame =
      ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head><body>#{tables()}</body></html>)

    page = """
    <!doctype html>
    <html><head><meta charset="utf-8"></head>
    <body>
    <script type="text/plain" id="src">#{String.replace(frame, "</script", "<\\/script")}</script>
    <script type="module">
    const out = []
    for (const width of #{JSON.encode!(@widths)}) {
      const frame = document.createElement("iframe")
      frame.style.cssText = `width: ${width}px; height: 900px; border: 0`
      const loaded = new Promise((r) => { frame.onload = r })
      frame.srcdoc = document.getElementById("src").textContent
      document.body.append(frame)
      await loaded
      for (const table of frame.contentDocument.querySelectorAll(".data-table")) {
        const heads = [...table.querySelectorAll("thead th")]
        const cells = [...table.querySelectorAll("tbody td")]
        const shown = heads.filter((th) => th.getClientRects().length)
        const columns = shown.map((th) => {
          const icon = th.querySelector(".data-table-sort-icon").getBoundingClientRect()
          const label = th.querySelector(".data-table-sort-label").getBoundingClientRect()
          return {
            label: th.textContent.trim(),
            head: getComputedStyle(th).textAlign,
            cell: getComputedStyle(cells[heads.indexOf(th)]).textAlign,
            arrow: icon.right <= label.left ? "before" : icon.left >= label.right ? "after" : "over",
          }
        })
        out.push({ width: frame.contentWindow.innerWidth, table: table.id, columns })
      }
      frame.remove()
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
    profile = Path.join(dir, "profile")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn -> System.cmd(@node, [script, @chrome, file, profile]) end)

    JSON.decode!(out)
  end

  # the rightmost column at a width, from the widths hide_below documents
  defp last_shown("last-always", _width), do: "Updated"
  defp last_shown("last-sm", width), do: if(width >= 640, do: "Updated", else: "Total")
  defp last_shown("last-md", width), do: if(width >= 768, do: "Updated", else: "Total")
  defp last_shown("last-lg", width), do: if(width >= 1024, do: "Updated", else: "Total")
  defp last_shown("last-xl", width), do: if(width >= 1280, do: "Updated", else: "Total")

  defp last_shown("one-per-width", width) do
    cond do
      width >= 1280 -> "Updated"
      width >= 1024 -> "Owner"
      width >= 768 -> "Placed"
      width >= 640 -> "Status"
      true -> "Total"
    end
  end

  defp last_shown("lg-then-sm", width), do: if(width >= 640, do: "Status", else: "Name")

  test "only the rightmost column shown is right-aligned, at every width" do
    results = run_in_chrome()
    assert length(results) == length(@widths) * 7
    assert results |> Enum.map(& &1["width"]) |> Enum.uniq() == @widths

    for %{"width" => width, "table" => table, "columns" => columns} <- results do
      msg = "#{table} at #{width}px: #{inspect(columns, pretty: true)}"
      [first | rest] = columns
      last = List.last(columns)

      assert last["label"] == last_shown(table, width), msg

      for column <- rest do
        end? = column == last
        align = if end?, do: "end", else: "start"
        assert column["head"] == align, msg
        assert column["cell"] == align, msg
        assert column["arrow"] == if(end?, do: "before", else: "after"), msg
      end

      # the first column never is, even when it's the only one left
      assert first["head"] == "start", msg
      assert first["cell"] == "start", msg
      assert first["arrow"] == "after", msg
    end
  end
end
