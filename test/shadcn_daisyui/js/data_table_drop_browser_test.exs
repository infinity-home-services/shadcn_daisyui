defmodule ShadcnDaisyui.JS.DataTableDropBrowserTest do
  # <.data_table>'s `drop` in headless Chrome with the real theme CSS (same
  # harness as the other *_browser_test files): at every width columns drop in
  # the order given, none that stays is narrower than its width, the rightmost
  # one left is right-aligned, and a dropped column's words show in its place.
  # The table sits beside a 16rem sidebar, so the window's width isn't its own.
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

  @sidebar 256
  @widths Enum.map([360, 480, 560, 640, 700, 768, 860, 1024, 1280, 1700], &(&1 + @sidebar))

  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; display: grid; grid-template-columns: 256px minmax(0, 1fr); font: 14px/20px sans-serif; }
    button { font: inherit; background: none; border: 0; padding: 0; }
    .w-28 { width: 7rem; } .w-32 { width: 8rem; } .w-40 { width: 10rem; } .w-44 { width: 11rem; }
    .table { width: 100%; border-collapse: collapse; }
    .table :where(th, td) { padding: 0.75rem 1rem; vertical-align: middle; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp tables do
    assigns = %{rows: [%{id: 1, name: "Pat Lee"}]}

    render(~H"""
    <.data_table id="orders" rows={@rows}>
      <:col :let={{r, dropped}} label="Name" sort="name" drop="never" min={12} with_dropped>
        {r.name}<span class="said" {dropped.("Owner")}>Sam Ortiz</span>
      </:col>
      <:col label="Placed" sort="placed" drop={1} class="w-40">Monday</:col>
      <:col label="Owner" sort="owner" drop={3} class="w-44">Sam Ortiz</:col>
      <:col label="Status" sort="status" drop="never" class="w-32">Paid</:col>
      <:col label="Total" sort="total" drop={2} class="w-28">$10</:col>
    </.data_table>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    frame =
      ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head><body><div></div>#{tables()}</body></html>)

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
            width: th.getBoundingClientRect().width,
            head: getComputedStyle(th).textAlign,
            cell: getComputedStyle(cells[heads.indexOf(th)]).textAlign,
            arrow: icon.right <= label.left ? "before" : icon.left >= label.right ? "after" : "over",
          }
        })
        out.push({ width: frame.contentWindow.innerWidth, said: table.querySelector(".said").getClientRects().length > 0, columns })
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

  # 12 + 8 always (320px), Owner 11 more (496, so 512), Total 7 more (608),
  # Placed 10 more (768)
  defp shown(width) when width >= 768, do: ~w(Name Placed Owner Status Total)
  defp shown(width) when width >= 608, do: ~w(Name Owner Status Total)
  defp shown(width) when width >= 512, do: ~w(Name Owner Status)
  defp shown(_width), do: ~w(Name Status)

  @least %{"Name" => 192, "Placed" => 160, "Owner" => 176, "Status" => 128, "Total" => 112}

  test "columns drop in order, by the table's own width" do
    results = run_in_chrome()
    assert Enum.map(results, & &1["width"]) == @widths

    for %{"width" => window, "said" => said, "columns" => columns} <- results do
      msg = "#{window}px: #{inspect(columns, pretty: true)}"
      labels = Enum.map(columns, & &1["label"])

      assert labels == shown(window - @sidebar), msg
      assert said == "Owner" not in labels, msg

      for {column, i} <- Enum.with_index(columns) do
        assert column["width"] >= @least[column["label"]] - 0.5, msg
        end? = i > 0 and i == length(columns) - 1
        assert column["head"] == if(end?, do: "end", else: "start"), msg
        assert column["cell"] == column["head"], msg
        assert column["arrow"] == if(end?, do: "before", else: "after"), msg
      end
    end
  end
end
