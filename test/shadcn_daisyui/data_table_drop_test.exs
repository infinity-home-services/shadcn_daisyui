defmodule ShadcnDaisyui.Components.DataTableDropTest do
  # Which columns drop first (`drop`): the widths the component works out.
  # data_table_drop_browser_test checks what shows.
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.DataTable, only: [data_table: 1]

  @css File.read!(Path.expand("../../priv/static/shadcn-daisyui.css", __DIR__))

  defp heads(template) do
    template
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("thead th")
    |> Enum.map(fn th ->
      below = LazyHTML.attribute(th, "data-drop-below") |> List.first()

      {th |> LazyHTML.text() |> String.trim(), below,
       LazyHTML.attribute(th, "data-end-below") |> List.first()}
    end)
  end

  test "each column drops under the room it and the ones that outlast it need" do
    assigns = %{rows: [%{id: 1}]}

    # 14 + 9 always; Owner 8 more is 31, Next 11 more is 42, Service 8 more is 50
    assert heads(~H"""
           <.data_table id="t" rows={@rows}>
             <:col label="Name" drop="never" min={14}>Pat</:col>
             <:col label="Service" drop={1} class="w-32">Repair</:col>
             <:col label="Next" drop={2} class="w-36 sm:w-44">Call</:col>
             <:col label="Status" drop="never" class={["w-36", nil]}>Open</:col>
             <:col label="Owner" drop={3} class="w-32">Sam</:col>
           </.data_table>
           """) == [
             {"Name", nil, nil},
             {"Service", "50", nil},
             {"Next", "42", nil},
             {"Status", nil, "32"},
             {"Owner", "32", "all"}
           ]
  end

  test "the checkbox column counts, the same number drops together, no width is 12rem" do
    assigns = %{rows: [%{id: 1}]}

    # 12 + 6 + 6 + 2.75 is 26.75
    assert [{"", nil, nil}, {"Name", nil, nil}, {"A", "28", nil}, {"B", "28", "all"}] =
             heads(~H"""
             <.data_table id="t" rows={@rows} selectable>
               <:col label="Name" drop="never">Pat</:col>
               <:col label="A" drop={1} class="w-24">1</:col>
               <:col label="B" drop={1} class="w-24">2</:col>
             </.data_table>
             """)
  end

  test "an explicit align keeps it at every width" do
    assigns = %{rows: []}

    assert [_name, {"Total", nil, nil}] =
             heads(~H"""
             <.data_table id="t" rows={@rows}>
               <:col label="Name" drop="never">Pat</:col>
               <:col label="Total" drop="never" align="left" class="w-24">1</:col>
             </.data_table>
             """)
  end

  test "with_dropped says what shows only while a column is dropped" do
    assigns = %{rows: [%{id: 1, name: "Pat"}]}

    html =
      ~H"""
      <.data_table id="t" rows={@rows}>
        <:col :let={{row, dropped}} label="Name" drop="never" with_dropped>
          {row.name}<i id="owner" {dropped.("Owner")}></i><i id="status" {dropped.("Status")}></i><i
            id="gone"
            {dropped.("Not here")}
          ></i>
        </:col>
        <:col label="Owner" drop={1} class="w-32">Sam</:col>
        <:col label="Status" drop="never" class="w-24">Open</:col>
      </.data_table>
      """
      |> Phoenix.HTML.Safe.to_iodata()
      |> IO.iodata_to_binary()

    assert html =~ ~s(<i id="owner" data-dropped-below="26"></i>)
    assert html =~ ~s(<i id="status" hidden></i>)
    assert html =~ ~r/<i id="gone"\s*><\/i>/
  end

  test "once one column has drop, a column without it raises, and one has to stay" do
    assigns = %{rows: []}

    assert_raise ArgumentError, ~r/#t: column "Total" needs drop/, fn ->
      heads(~H"""
      <.data_table id="t" rows={@rows}>
        <:col label="Name" drop="never">Pat</:col>
        <:col label="Total">1</:col>
      </.data_table>
      """)
    end

    assert_raise ArgumentError, ~r/names the row/, fn ->
      heads(~H"""
      <.data_table id="t" rows={@rows}>
        <:col label="Name" drop={1}>Pat</:col>
      </.data_table>
      """)
    end
  end

  test "the theme has a rule for every step the component can use" do
    for width <- 16..160//2 do
      assert @css =~
               ~s(@container data-table (width < #{width}rem\) { .data-table [data-drop-below="#{width}"])

      assert @css =~
               ~s(@container data-table (width >= #{width}rem\) { .data-table [data-dropped-below="#{width}"])
    end
  end
end
