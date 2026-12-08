defmodule ShadcnDaisyui.Components.ChartTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Chart

  alias ShadcnDaisyui.Components.Chart

  defp render(template) do
    template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()
  end

  defp unescape(s) do
    s
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&amp;", "&")
  end

  # the figure's data-config, decoded
  defp config(html, id) do
    [_, json] = Regex.run(~r/<figure id="#{id}"[^>]*data-config="([^"]*)"/, html)
    json |> unescape() |> JSON.decode!()
  end

  # the hidden table: {head, rows}
  defp table(html) do
    [_, t] = Regex.run(~r{<table data-slot="chart-table">(.*?)</table>}s, html)
    [_, caption] = Regex.run(~r{<caption>(.*?)</caption>}s, t)

    head =
      Regex.scan(~r{<th scope="col">(.*?)</th>}s, t, capture: :all_but_first) |> List.flatten()

    rows =
      ~r{<tr>\s*<th scope="row">(.*?)</th>(.*?)</tr>}s
      |> Regex.scan(t, capture: :all_but_first)
      |> Enum.map(fn [label, cells] ->
        {label, Regex.scan(~r{<td>(.*?)</td>}s, cells, capture: :all_but_first) |> List.flatten()}
      end)

    {caption, head, rows}
  end

  @bars %{
    type: "bar",
    data: %{
      labels: ["Mon 13", "Tue 14"],
      datasets: [%{label: "Sales", data: [18_400, 22_100.5]}]
    },
    options: %{scales: %{y: %{ticks: %{format: %{style: "currency", currency: "USD"}}}}}
  }

  describe "chart/1" do
    test "a figure with the hook, the config as JSON, and an ignored canvas box" do
      assigns = %{config: @bars}
      html = render(~H|<.chart id="sales" label="Sales by day" config={@config} class="mt-4" />|)

      assert html =~ ~s(<figure id="sales" class="chart mt-4" data-slot="chart")
      assert html =~ ~s(phx-hook="ShadcnChart")
      assert html =~ ~s(data-label="Sales by day")
      assert html =~ ~s(id="sales-canvas" data-slot="chart-canvas")
      assert html =~ ~s(phx-update="ignore")
      assert html =~ ~s(role="img" aria-label="Sales by day")
      assert html =~ ~s(<div data-slot="chart-status" class="sr-only" aria-live="polite"></div>)
      # the table of numbers is hidden by a div around it, never by sr-only on
      # the table itself (Safari painted its caption over the chart)
      assert html =~
               ~r{<div class="sr-only">\s*<table data-slot="chart-table">\s*<caption>Sales by day</caption>}

      refute html =~ ~r{<table[^>]*sr-only}
      refute html =~ "data-on-click"
      refute html =~ "aria-roledescription"

      assert config(html, "sales") == %{
               "type" => "bar",
               "data" => %{
                 "labels" => ["Mon 13", "Tue 14"],
                 "datasets" => [%{"label" => "Sales", "data" => [18_400, 22_100.5]}]
               },
               "options" => %{
                 "scales" => %{
                   "y" => %{
                     "ticks" => %{"format" => %{"style" => "currency", "currency" => "USD"}}
                   }
                 }
               }
             }
    end

    test "on_click: the event, the target, and an application role" do
      assigns = %{config: @bars}

      html =
        render(~H"""
        <.chart id="sales" label="Sales" config={@config} on_click="open_day" target="#panel" />
        """)

      assert html =~ ~s(data-on-click="open_day")
      assert html =~ ~s(phx-target="#panel")
      assert html =~ ~s(role="application" aria-roledescription="chart" aria-label="Sales")
    end

    test "canvas_class sizes the canvas box" do
      assigns = %{config: @bars}
      html = render(~H|<.chart id="c" label="C" config={@config} canvas_class="h-80" />|)
      assert html =~ ~s(data-slot="chart-canvas" class="h-80")
    end

    test "the numbers render as a hidden table captioned by the label" do
      assigns = %{config: @bars}
      html = render(~H|<.chart id="sales" label="Sales by day" config={@config} />|)

      assert table(html) ==
               {"Sales by day", ["Sales"], [{"Mon 13", ["18,400"]}, {"Tue 14", ["22,100.5"]}]}
    end

    test "format turns the table's numbers into text" do
      assigns = %{config: @bars, money: &("$" <> Chart.format_number(round(&1)))}
      html = render(~H|<.chart id="s" label="Sales" config={@config} format={@money} />|)
      {_, _, rows} = table(html)
      assert rows == [{"Mon 13", ["$18,400"]}, {"Tue 14", ["$22,101"]}]
    end

    test "a column per dataset, end labels as the last column, gaps as -" do
      config = %{
        type: "bar",
        data: %{
          labels: ["Pat Lee", "Sam Okafor"],
          datasets: [
            %{label: "Margin", data: [9_310, nil]},
            %{label: "Rest of the sale", data: [15_190, 14_170]}
          ]
        },
        options: %{
          indexAxis: "y",
          plugins: %{endLabels: %{labels: ["$24,500 · 38% margin", "$21,800 · 35% margin"]}}
        }
      }

      assigns = %{config: config}
      html = render(~H|<.chart id="lb" label="Leaderboard" config={@config} />|)

      assert table(html) ==
               {"Leaderboard", ["Margin", "Rest of the sale", ""],
                [
                  {"Pat Lee", ["9,310", "15,190", "$24,500 · 38% margin"]},
                  {"Sam Okafor", ["-", "14,170", "$21,800 · 35% margin"]}
                ]}
    end

    test "a pie's slices are its rows; string keys work too" do
      config = %{
        "type" => "doughnut",
        "data" => %{
          "labels" => ["Website", "Referral"],
          "datasets" => [%{"label" => "Leads", "data" => [46, 28]}]
        }
      }

      assigns = %{config: config}
      html = render(~H|<.chart id="pie" label="Leads by source" config={@config} />|)

      assert table(html) ==
               {"Leads by source", ["Leads"], [{"Website", ["46"]}, {"Referral", ["28"]}]}
    end

    test "a scatter chart lists its points" do
      config = %{
        type: "scatter",
        data: %{datasets: [%{label: "Jobs", data: [%{x: 3, y: 1200}, %{x: 5, y: 2_400}]}]}
      }

      assigns = %{config: config}
      html = render(~H|<.chart id="sc" label="Jobs" config={@config} />|)

      assert table(html) ==
               {"Jobs", ["x", "y"], [{"Jobs", ["3", "1,200"]}, {"Jobs", ["5", "2,400"]}]}
    end

    test "labels and config text are escaped" do
      config = %{
        type: "bar",
        data: %{labels: ["<b>x</b>"], datasets: [%{label: "A&B", data: [1]}]}
      }

      assigns = %{config: config}
      html = render(~H|<.chart id="esc" label="Q&A <chart>" config={@config} />|)

      refute html =~ "<b>x</b>"
      assert html =~ "<caption>Q&amp;A &lt;chart&gt;</caption>"
      assert config(html, "esc")["data"]["labels"] == ["<b>x</b>"]
    end
  end

  describe "number_card/1" do
    test "label, value, the line under it, and a trend chart behind them" do
      assigns = %{trend: [{"Mon", 12_400}, {"Tue", 9_800}]}

      html =
        render(~H"""
        <.number_card id="sales" label="Sales" value="$42,000" trend={@trend}>
          Margin $14,700 (35%)
        </.number_card>
        """)

      assert html =~ ~r{<div id="sales" class="card number-card\s*" data-slot="number-card">}
      assert html =~ ~r{<p class="number-card-label">\s*Sales\s*</p>}
      assert html =~ ~s(<p class="number-card-value">$42,000</p>)
      assert html =~ ~r{<p class="number-card-description">\s*Margin \$14,700 \(35%\)\s*</p>}

      assert html =~ ~s(<figure id="sales-trend" class="chart number-card-trend")
      assert html =~ ~s(data-variant="trend")
      assert html =~ ~s(aria-hidden="true")

      cfg = config(html, "sales-trend")
      assert cfg["type"] == "line"
      assert cfg["data"]["labels"] == ["Mon", "Tue"]

      assert cfg["data"]["datasets"] == [
               %{
                 "label" => "Sales",
                 "data" => [12_400, 9_800],
                 "color" => "chart-1",
                 "fill" => "start",
                 "spanGaps" => true
               }
             ]

      assert cfg["options"]["plugins"] == %{
               "legend" => %{"display" => false},
               "tooltip" => %{"enabled" => false}
             }

      assert cfg["options"]["scales"] == %{
               "x" => %{"display" => false},
               "y" => %{"display" => false}
             }

      # no layout: the hook draws variant="trend" edge to edge, and a padding here
      # would replace its own
      assert Map.keys(cfg["options"]) == ["plugins", "scales"]

      assert {"Sales trend", ["Sales"], [{"Mon", ["12,400"]}, {"Tue", ["9,800"]}]} = table(html)
    end

    test "bare numbers are numbered; color picks the trend's token" do
      assigns = %{}

      html =
        render(
          ~H|<.number_card id="rate" label="Close rate" value="38%" trend={[31, 34]} color="chart-3" />|
        )

      cfg = config(html, "rate-trend")
      assert cfg["data"]["labels"] == ["1", "2"]
      assert [%{"color" => "chart-3"}] = cfg["data"]["datasets"]
      refute html =~ "number-card-description"
    end

    test "nil points at the ends are dropped; those in the middle stay, to be bridged" do
      assigns = %{
        trend: [{"Mon", nil}, {"Tue", nil}, {"Wed", 3}, {"Thu", nil}, {"Fri", 5}, {"Sat", nil}]
      }

      html = render(~H|<.number_card id="sales" label="Sales" value="$8" trend={@trend} />|)

      cfg = config(html, "sales-trend")
      assert cfg["data"]["labels"] == ["Wed", "Thu", "Fri"]
      assert [%{"data" => [3, nil, 5], "spanGaps" => true}] = cfg["data"]["datasets"]

      # the table lists what the line draws
      assert {"Sales trend", ["Sales"], [{"Wed", ["3"]}, {"Thu", _}, {"Fri", ["5"]}]} =
               table(html)
    end

    test "bare numbers are numbered from the first point that's left" do
      assigns = %{}

      html =
        render(~H|<.number_card id="rate" label="Rate" value="1" trend={[nil, 3, 4, nil]} />|)

      cfg = config(html, "rate-trend")
      assert cfg["data"]["labels"] == ["1", "2"]
      assert [%{"data" => [3, 4]}] = cfg["data"]["datasets"]
    end

    test "fewer than two points left, no trend" do
      for trend <- [
            [],
            [nil],
            [nil, nil],
            [5],
            [nil, 5],
            [5, nil],
            [nil, 5, nil],
            [{"Mon", nil}, {"Tue", 5}]
          ] do
        assigns = %{trend: trend}
        html = render(~H|<.number_card id="avg" label="Average" value="$5" trend={@trend} />|)

        refute html =~ "<figure", inspect(trend)
        refute html =~ "ShadcnChart", inspect(trend)
        assert html =~ ~s(<p class="number-card-value">$5</p>)
      end
    end

    test "help: a ? beside the label, its text tied to it" do
      assigns = %{}

      html =
        render(~H"""
        <.number_card id="rate" label="Same Day rate" value="38%" help="Initial appointments sold." />
        """)

      assert html =~ ~s(class="dropdown dropdown-hover number-card-help")
      assert html =~ ~s(aria-label="About Same Day rate")
      assert html =~ ~s(aria-describedby="rate-help")

      assert html =~
               ~s(<span id="rate-help" role="tooltip" class="dropdown-content number-card-help-content">Initial appointments sold.</span>)
    end

    test "changes: a badge naming the period, then the difference and the change, toned" do
      assigns = %{}

      html =
        render(~H"""
        <.number_card id="sales" label="Sales" value="$42,000">
          3 sales
          <:change vs="vs PP" by="+$8,000" percent="+24%" direction="up" />
          <:change vs="vs PY" percent="-3%" direction="down" />
          <:change vs="vs plan" by="$0" direction="flat" />
        </.number_card>
        """)

      groups =
        html
        |> String.split(~s(<span class="number-card-change-group">), trim: true)
        |> tl()

      assert [first, second, third] = groups
      assert text(first) =~ ~r/vs PP\s*\+\$8,000\s*\+24%/
      assert length(Regex.scan(~r/data-tone="good"/, first)) == 2
      assert first =~ ~s(<span class="hero-arrow-up-mini" aria-hidden="true"></span>)
      assert second =~ ~s(data-tone="bad")
      assert second =~ "hero-arrow-down-mini"
      refute second =~ "+$"
      assert third =~ ~s(data-tone="neutral")
      refute third =~ "hero-minus-mini"
    end

    test "changes: when down is good news, down is good" do
      assigns = %{}

      html =
        render(~H"""
        <.number_card id="cost" label="Costs" value="$9,000">
          <:change vs="vs PP" percent="-5%" direction="down" good="down" />
          <:change vs="vs PY" percent="+5%" direction="up" good="none" />
        </.number_card>
        """)

      assert html =~ ~s(data-tone="good")
      assert html =~ ~s(data-tone="neutral")
      refute html =~ ~s(data-tone="bad")
    end

    test "a link: the label opens it, the whole card its target" do
      assigns = %{}

      html =
        render(~H"""
        <.number_card id="sales" label="Sales" value="$42,000" patch="/board?open=sales" help="What sold." />
        """)

      assert html =~
               ~r{<a href="/board\?open=sales" data-phx-link="patch" data-phx-link-state="push" class="number-card-link">\s*Sales\s*</a>}

      # the help is beside the link, never inside it
      refute html =~ ~r{<a [^>]*number-card-link[^>]*>(?:(?!</a>).)*number-card-help}s
    end

    test "no trend, no chart" do
      assigns = %{}
      html = render(~H|<.number_card id="avg" label="Average sale" value="$3,818" />|)
      refute html =~ "<figure"
      refute html =~ "ShadcnChart"
    end
  end

  @hours ["6 AM", "7 AM", "8 AM", "9 AM", "10 AM", "11 AM", "12 PM"]

  defp heatmap(overrides \\ %{}) do
    base = %{
      type: "heatmap",
      data: %{
        labels: @hours,
        yLabels: ~w(Mon Tue),
        yTitles: ~w(Monday Tuesday),
        datasets: [
          %{label: "Views", data: [[0, 1, 4, 12, 8, nil, 3], [2, 6, 9, 11, 0, 5, 1_200]]}
        ]
      },
      options: %{scales: %{x: %{ticks: %{every: 3}}}}
    }

    Map.merge(base, overrides, fn
      _, %{} = a, %{} = b -> Map.merge(a, b)
      _, _, b -> b
    end)
  end

  # every cell as {x, y, level, title, value}
  defp cells(html) do
    ~r{<span class="heatmap-cell" data-cell data-x="(\d+)" data-y="(\d+)" data-level="([^"]+)" data-title="([^"]*)" data-value="([^"]*)"}
    |> Regex.scan(html, capture: :all_but_first)
    |> Enum.map(fn [x, y, level, title, value] ->
      {String.to_integer(x), String.to_integer(y), level, title, value}
    end)
  end

  describe "chart/1 with type heatmap" do
    test "a grid the server renders: a focusable box, the hook, no canvas and no JSON" do
      assigns = %{config: heatmap()}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} class="mt-4" />|)

      assert html =~ ~s(<figure id="usage" class="chart chart-heatmap mt-4" data-slot="chart")
      assert html =~ ~s(data-type="heatmap")
      assert html =~ ~s(phx-hook="ShadcnChart")
      assert html =~ ~r{id="usage-heatmap" data-slot="chart-canvas" class="heatmap\s*"}
      assert html =~ ~s(role="img" aria-label="Views by hour" tabindex="0")
      assert html =~ ~s(data-name="Views" data-columns="7" data-rows="2")
      # the series colour comes from a token, set on the box and the legend
      assert html =~ ~s(style="--heatmap-color: var\(--chart-1\)")
      refute html =~ "<canvas"
      refute html =~ "data-config"
      # the grid is LiveView's; only the live region (and the tooltip the hook
      # puts beside it) is left alone
      assert html =~
               ~r{<div id="usage-live" phx-update="ignore">\s*<div data-slot="chart-status" class="sr-only" aria-live="polite"></div>\s*</div>}

      refute html =~ ~s(id="usage-heatmap" phx-update)
      refute html =~ "data-key"
      refute html =~ "data-series"
    end

    test "each cell's level: 0 for zero, 1-4 by its share of the largest, none when missing" do
      assigns = %{config: heatmap()}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} />|)
      cells = cells(html)

      assert length(cells) == 14
      levels = for {_, y, level, _, _} <- cells, y == 0, do: level
      # the largest is 1,200: everything else on Monday is a sliver of it
      assert levels == ["0", "1", "1", "1", "1", "none", "1"]
      assert {6, 1, "4", "Tuesday, 12 PM", "1,200"} in cells
      assert {0, 0, "0", "Monday, 6 AM", "0"} in cells
      assert {5, 0, "none", "Monday, 11 AM", "-"} in cells
    end

    test "levels step by quarters of the largest value, or of options.max" do
      config =
        heatmap(%{
          data: %{
            datasets: [
              %{
                label: "Views",
                data: [[0, 1, 25, 26, 50, 75, 100], [100, 100, 100, 100, 100, 100, 100]]
              }
            ]
          }
        })

      assigns = %{config: config}
      html = render(~H|<.chart id="q" label="Q" config={@config} />|)
      levels = for {_, 0, level, _, _} <- cells(html), do: level
      assert levels == ["0", "1", "1", "2", "2", "3", "4"]

      # a fixed top: the shades don't move when the data does
      assigns = %{config: put_in(config, [:options, :max], 200)}
      html = render(~H|<.chart id="q" label="Q" config={@config} />|)
      levels = for {_, 0, level, _, _} <- cells(html), do: level
      assert levels == ["0", "1", "1", "1", "1", "2", "2"]
      assert html =~ ~r{<span>0</span>\s*<span class="heatmap-legend-scale">}
      assert html =~ ~r{</span>\s*<span>200</span>\s*</div>}
    end

    test "row labels and column ticks: every nth tick shown, titles in the tooltip" do
      assigns = %{config: heatmap()}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} />|)

      assert Regex.scan(~r{<span class="heatmap-label">([^<]*)</span>}, html,
               capture: :all_but_first
             ) ==
               [["Mon"], ["Tue"], [""]]

      assert Regex.scan(~r{<span class="heatmap-tick">([^<]*)</span>}, html,
               capture: :all_but_first
             )
             |> List.flatten() == ["6 AM", "", "", "9 AM", "", "", "12 PM"]

      # without titles, the labels name the cells
      assigns = %{config: put_in(heatmap(), [:data, :yTitles], nil)}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} />|)
      assert {3, 1, _, "Tue, 9 AM", "11"} = Enum.find(cells(html), &match?({3, 1, _, _, _}, &1))
    end

    test "the legend: 0, a swatch per level, the largest; hidden by plugins.legend.display" do
      assigns = %{config: heatmap()}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} />|)

      assert html =~
               ~r{<div class="heatmap-legend" style="--heatmap-color: var\(--chart-1\)" aria-hidden="true">\s*<span>0</span>}

      assert html =~ ~r{<span>1,200</span>\s*</div>}

      assert Regex.scan(~r{<span class="heatmap-cell" data-level="(\d)"></span>}, html,
               capture: :all_but_first
             )
             |> List.flatten() == ~w(0 1 2 3 4)

      assigns = %{config: put_in(heatmap(), [:options, :plugins], %{legend: %{display: false}})}
      html = render(~H|<.chart id="usage" label="Views by hour" config={@config} />|)
      refute html =~ "heatmap-legend"
    end

    test "a dataset's color picks another chart token; anything else stays chart-1" do
      for {color, var} <- [
            {"chart-3", "--chart-3"},
            {"#ff0000", "--chart-1"},
            {"red;x:y", "--chart-1"}
          ] do
        config =
          put_in(heatmap(), [:data, :datasets], [%{label: "Views", color: color, data: [[1]]}])

        assigns = %{config: config}
        html = render(~H|<.chart id="c" label="C" config={@config} />|)
        assert html =~ ~s(style="--heatmap-color: var\(#{var}\)")
      end
    end

    test "on_click: an application, cells carry their column's key and row's key" do
      config = put_in(heatmap(), [:data, :keys], ~w(6 7 8 9 10 11 12))
      config = put_in(config, [:data, :yKeys], ~w(mon tue))
      assigns = %{config: config}

      html =
        render(
          ~H|<.chart id="usage" label="Views by hour" config={@config} on_click="open_hour" target="#panel" />|
        )

      assert html =~ ~s(data-on-click="open_hour")
      assert html =~ ~s(phx-target="#panel")
      assert html =~ ~s(role="application" aria-roledescription="chart")

      assert html =~
               ~s(data-x="3" data-y="1" data-level="1" data-title="Tuesday, 9 AM" data-value="11" data-key="9" data-series="tue")
    end

    test "the hidden table: a row per row title, a column per column title, format writes the numbers" do
      assigns = %{config: heatmap()}

      html =
        render(~H"""
        <.chart id="usage" label="Views by hour" config={@config} format={&"#{&1} views"} />
        """)

      {caption, head, rows} = table(html)
      assert caption == "Views by hour"
      assert head == @hours

      assert rows == [
               {"Monday",
                ["0 views", "1 views", "4 views", "12 views", "8 views", "-", "3 views"]},
               {"Tuesday",
                ["2 views", "6 views", "9 views", "11 views", "0 views", "5 views", "1200 views"]}
             ]

      # the tooltip says the same
      assert html =~ ~s(data-title="Tuesday, 12 PM" data-value="1200 views")
      assert Chart.table(heatmap(), &Chart.format_number/1).head == @hours
    end

    test "short or missing rows are missing values; floats are numbers" do
      config =
        put_in(heatmap(), [:data, :datasets], [
          %{label: "Hours", data: [[1.5, 3], nil]}
        ])

      assigns = %{config: config}
      html = render(~H|<.chart id="h" label="Hours" config={@config} />|)
      cells = cells(html)
      assert {0, 0, "2", "Monday, 6 AM", "1.5"} in cells
      assert {1, 0, "4", "Monday, 7 AM", "3"} in cells
      assert {2, 0, "none", "Monday, 8 AM", "-"} in cells
      assert Enum.all?(for({_, 1, level, _, _} <- cells, do: level), &(&1 == "none"))
    end
  end

  # The text of some markup, tags dropped and spaces squeezed
  defp text(html), do: html |> String.replace(~r/<[^>]+>/, " ") |> String.replace(~r/\s+/, " ")

  describe "format_number/1" do
    test "groups digits, keeps up to two decimals, passes text through" do
      assert Chart.format_number(0) == "0"
      assert Chart.format_number(999) == "999"
      assert Chart.format_number(24_500) == "24,500"
      assert Chart.format_number(-1_234_567) == "-1,234,567"
      assert Chart.format_number(1234.5) == "1,234.5"
      assert Chart.format_number(-0.125) == "-0.13"
      assert Chart.format_number(12.0) == "12"
      assert Chart.format_number("n/a") == "n/a"
    end
  end

  describe "encode/1" do
    test "JSON for maps, lists, numbers, booleans, nil, atoms and strings" do
      json = Chart.encode(%{a: [1, 2.5, true, nil, :x], b: "q\"\\\n\t<"})
      assert JSON.decode!(json) == %{"a" => [1, 2.5, true, nil, "x"], "b" => "q\"\\\n\t<"}
    end

    test "structs with String.Chars encode as strings; others raise" do
      assert Chart.encode(~D[2026-10-28]) == ~s("2026-10-28")
      assert_raise ArgumentError, ~r/can't encode/, fn -> Chart.encode(%{t: {1, 2}}) end
      assert_raise ArgumentError, ~r/can't encode/, fn -> Chart.encode(MapSet.new([1])) end
    end
  end
end
