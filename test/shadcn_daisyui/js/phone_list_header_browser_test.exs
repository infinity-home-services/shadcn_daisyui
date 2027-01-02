defmodule ShadcnDaisyui.JS.PhoneListHeaderBrowserTest do
  # A list's and a record's header on a phone, in headless Chrome with the real
  # theme CSS and JS, each width an iframe (its own viewport): the tools sit on
  # the title's line, the views are one button on the column names' line, the
  # button that adds floats over the dock, and the search opens over the title
  # until Cancel. A wide window keeps its bar. In an app whose command says what
  # it covers, the shell's search icon opens the list's search, with a switch.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.DataTable
  import ShadcnDaisyui.Components.Overlay, only: [command: 1]
  import ShadcnDaisyui.Components.Record
  import ShadcnDaisyui.Components.Shell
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
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")

  @widths [360, 430, 1024]

  # the bits of Tailwind and daisyUI the layout depends on
  @base """
  *, ::before, ::after { box-sizing: border-box; } body, h1, p { margin: 0; }
  button { border: 0; padding: 0; } [hidden] { display: none !important; }
  table { width: 100%; border-collapse: collapse; } th, td { padding: 12px 16px; }
  .dock, .btn, .input, .tab, .tabs:not(.search-scope) { display: flex; align-items: center; }
  .card { display: flex; flex-direction: column; } .reveal:not([data-open]) { display: none; }
  .size-4 { display: inline-block; width: 16px; height: 16px; }
  """

  @nav [
    %{
      label: nil,
      items: [%{id: "orders", label: "Orders", path: "#orders", icon: "hero-document"}]
    }
  ]

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp page("list") do
    assigns = %{
      nav: @nav,
      views: [
        %{key: "all", label: "All", count: 40, path: "#all", active: true, own: []},
        %{key: "open", label: "Open", count: 12, path: "#open"},
        %{key: "mine", label: "Mine", count: 3, path: "#mine", group: "Saved views", saved: true}
      ]
    }

    render(~H"""
    <.app_shell nav={@nav} active="orders" person={%{name: "Pat Lee", email: "pat@example.com"}} wide fill>
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      <.page_header>
        Opportunities
        <:actions>
          <button type="button" id="add" class="btn btn-primary btn-sm">
            <span class="hero-plus size-4"></span> New order
          </button>
        </:actions>
      </.page_header>
      <.table_toolbar id="tb" views={@views} chips={[{"plan", "Pro"}]} placeholder="Name or number">
        <:filter key="plan" label="Plan">Plan</:filter>
        <:more><button type="button" class="btn btn-square">More</button></:more>
      </.table_toolbar>
      <.data_table id="orders" rows={Enum.to_list(1..40)} row_id={& &1}>
        <:col :let={n} label="Name">Order {n}</:col>
        <:col :let={n} label="Status" class="w-32">Open {n}</:col>
      </.data_table>
    </.app_shell>
    """)
  end

  defp page("one") do
    assigns = %{nav: @nav, state: %ShadcnDaisyui.DataTable.State{search: "pat"}}

    render(~H"""
    <.app_shell nav={@nav} active="orders" search="search" person={%{name: "Pat Lee", email: "pat@example.com"}} wide fill>
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      <.page_header>
        Orders
        <:below><.record_tabs id="tabs" tabs={[{"all", "All"}, {"late", "Late"}]} active="all" /></:below>
      </.page_header>
      <.table_toolbar id="tb" noun={{"order", "orders"}} placeholder="Name or number">
        <:filter key="plan" label="Plan">Plan</:filter>
      </.table_toolbar>
      <.data_table id="orders" rows={[]} row_id={& &1} state={@state}>
        <:col :let={n} label="Name">Order {n}</:col>
      </.data_table>
    </.app_shell>
    <.command id="search" everywhere="All of Atlas">
      <:item href="#pat">Pat Rivera</:item>
      <:item href="#sam">Sam Ode</:item>
    </.command>
    """)
  end

  defp page("record") do
    assigns = %{nav: @nav}

    render(~H"""
    <.app_shell nav={@nav} active="orders" person={%{name: "Pat Lee", email: "pat@example.com"}} wide>
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      <.page_header>
        Order 12
        <:below>
          <.record_tabs id="tabs" tabs={[{"details", "Details"}, {"activity", "Activity"}]} active="details" />
          <.section_nav id="sections" variant="select" sections={[{"a", "Contacts"}, {"b", "Files"}]} />
        </:below>
      </.page_header>
      <div class="card" id="a">A</div>
    </.app_shell>
    """)
  end

  defp frame(page) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    """
    <!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head>
    <body>#{page(page)}<script type="module">#{js}
    initShadcnDaisyui(); window.ready = true</script></body></html>
    """
  end

  defp run_in_chrome do
    sources =
      Enum.map_join(~w(list record one), "\n", fn page ->
        ~s(<script type="text/plain" id="#{page}">#{String.replace(frame(page), "</script", "<\\/script")}</script>)
      end)

    html = """
    <!doctype html>
    <html><head><meta charset="utf-8"></head>
    <body>
    #{sources}
    <script type="module">
    const errors = []
    const out = {}
    try {
    for (const page of ["list", "record", "one"]) for (const width of #{JSON.encode!(@widths)}) {
      const frame = document.createElement("iframe")
      frame.style.cssText = `width: ${width}px; height: 800px; border: 0`
      const loaded = new Promise((r) => { frame.onload = r })
      frame.srcdoc = document.getElementById(page).textContent.replaceAll("<\\\\/script", "</script")
      document.body.append(frame)
      await loaded
      const w = frame.contentWindow
      for (let i = 0; i < 100 && !w.ready; i++) await new Promise((r) => setTimeout(r, 20))
      const d = frame.contentDocument
      const $ = (s) => d.querySelector(s)
      const box = (s) => {
        const r = $(s).getBoundingClientRect()
        return { left: Math.round(r.left), top: Math.round(r.top), right: Math.round(r.right), bottom: Math.round(r.bottom), width: Math.round(r.width), height: Math.round(r.height) }
      }
      const key = `${page} ${width}`
      if (page === "record") {
        out[key] = { tabs: box(".record-tabs"), sections: box(".section-nav-trigger"), header: box(".sticky-top"), select: $(".section-nav-select").offsetHeight }
      } else if (page === "one") {
        const tick = () => new Promise((r) => setTimeout(r, 50))
        const shown = (s) => !!$(s).getClientRects().length
        const dialog = $("#search")
        const list = $(".table-toolbar-search input")
        const words = $("#search-search")
        const icon = $("#search-open-phone")
        const open = () => $("#search").dispatchEvent(new w.CustomEvent("shadcn:show-dialog", { bubbles: true }))
        const r = out[key] = { icon: shown("#search-open-phone"), own: w.getComputedStyle($(".table-toolbar-find")).opacity, filters: box(".table-toolbar-filters") }
        w.focus()
        open()
        r.all = dialog.open
        if (width < 768) {
          r.focused = d.activeElement === list
          r.box = box(".table-toolbar-search")
          r.hint = $(".table-toolbar-search-name").textContent
          r.hinted = shown(".table-toolbar-search-name") && !shown(".table-toolbar-search-hint")
          r.tabs = shown(".record-tabs")
          r.scope = box(".table-toolbar .search-scope")
          r.name = w.getComputedStyle($('.table-toolbar [data-scope="everywhere"]'), "::before").content
          r.emptyBefore = shown(".search-everywhere")
          list.value = "pat"
          r.empty = shown(".search-everywhere")
          $('.table-toolbar [data-scope="everywhere"]').click()
          await tick()
          r.over = dialog.open && words.value === "pat" && d.activeElement === words
          r.overTop = box("#search").top
          r.overBox = words.parentElement.getBoundingClientRect().top
          r.overScope = box("#search .search-scope")
          r.back = $('#search [data-scope="list"]').textContent
          words.value = "sam"
          let heard = 0
          list.addEventListener("input", () => { heard++ })
          $('#search [data-scope="list"]').click()
          await tick()
          r.carried = !dialog.open && list.value === "sam" && heard === 1 && d.activeElement === list
          list.blur()
          $(".search-everywhere").click()
          await tick()
          // the keyboard away: nothing in it wears a focus ring
          r.fromEmpty = dialog.open && words.value === "sam" && d.activeElement === dialog
          $("#search .command-cancel").click()
          await tick()
          r.ended = !dialog.open && list.value === ""
          $(".table-toolbar").remove()
          open()
          await tick()
          r.elsewhere = [dialog.open, words.value, shown("#search .search-scope")]
        } else {
          await tick()
          r.scope = shown("#search .search-scope") || shown(".table-toolbar .search-scope") || shown(".search-everywhere")
        }
      } else {
        const r = out[key] = {
          title: box(".page-header-title"), search: box(".table-toolbar-search"), filters: box(".table-toolbar-filters"),
          more: box(".table-toolbar-more"), views: box(".table-toolbar-views .tab-nav-list"), status: box("thead th:last-child"),
          row: box("tbody tr"), add: box("#add"), name: w.getComputedStyle($("thead th > *")).visibility,
          chip: w.getComputedStyle($("[data-chip]")).backgroundColor, primary: w.getComputedStyle($("#add")).backgroundColor,
          labels: [...d.querySelectorAll(".tab-nav-copies-label")].map((e) => e.textContent.trim()),
          folded: $(".table-toolbar-views").hasAttribute("data-collapsed"),
        }
        const scroll = $(".data-table-scroll")
        scroll.scrollTop = scroll.scrollHeight
        r.last = box("tbody tr:last-child")
        r.adds = box("#add")
        const input = $(".table-toolbar-search input")
        w.focus()
        input.focus()
        input.value = "12"
        r.open = box(".table-toolbar-search")
        r.heading = w.getComputedStyle($(".page-header-heading")).visibility
        input.blur()
        r.kept = box(".table-toolbar-search").width
        r.covered = w.getComputedStyle($(".page-header-heading")).visibility
        let heard = 0
        input.addEventListener("input", () => { heard++ })
        $("[data-toolbar-cancel]").click()
        r.closed = box(".table-toolbar-search").width
        r.cleared = input.value === "" && heard === 1
      }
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
    File.write!(file, html)

    script = Path.join(@root, "test/support/chrome_eval.mjs")
    profile = Path.join(dir, "profile")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn -> System.cmd(@node, [script, @chrome, file, profile]) end)

    JSON.decode!(out)
  end

  test "a phone's header is the title with its tools, and the views over the column names" do
    assert %{"errors" => [], "out" => out} = run_in_chrome()

    for width <- [360, 430] do
      r = out["list #{width}"]
      msg = "#{width}: #{inspect(r)}"

      # the tools: 36px squares on the title's line, right of it
      for tool <- ~w(search filters more) do
        assert r[tool]["width"] == 36 and r[tool]["height"] == 36, msg
        assert r[tool]["top"] >= r["title"]["top"] - 3, msg
        assert r[tool]["bottom"] <= r["title"]["bottom"] + 4, msg
      end

      assert r["title"]["height"] == 32, msg
      assert r["more"]["right"] == width - 16, msg

      # the views: one button, on the column names' line, its name hidden
      assert r["folded"], msg
      assert r["labels"] == ["Saved views"], msg
      assert r["views"]["top"] >= r["status"]["top"], msg
      assert r["views"]["bottom"] <= r["status"]["bottom"], msg
      assert r["views"]["right"] < r["status"]["left"], msg
      assert r["name"] == "hidden", msg
      # an added filter is filled
      assert r["chip"] == r["primary"], msg

      # the button that adds: a circle at the bottom right, the last row clear of it
      assert r["add"]["width"] == 56 and r["add"]["right"] == width - 16, msg
      assert r["last"]["bottom"] <= r["adds"]["top"], msg

      # the search takes the title's line, keeps it while it holds words, and Cancel empties it
      assert r["open"]["left"] == 16 and r["open"]["width"] > 200, msg
      assert r["heading"] == "hidden", msg
      assert r["kept"] == r["open"]["width"] and r["covered"] == "hidden", msg
      assert r["closed"] == 36 and r["cleared"], msg

      # a record's sections sit at the end of its tabs' line
      r = out["record #{width}"]
      msg = "record #{width}: #{inspect(r)}"
      assert r["sections"]["right"] == width - 16, msg
      assert r["sections"]["top"] >= r["tabs"]["top"], msg
      assert r["sections"]["bottom"] <= r["tabs"]["bottom"], msg
      assert r["header"]["bottom"] == r["tabs"]["bottom"], msg
    end

    # a wide window keeps its bar
    r = out["list 1024"]
    msg = inspect(r)
    assert r["search"]["top"] >= r["title"]["bottom"], msg
    assert r["status"]["top"] >= r["views"]["bottom"], msg
    assert r["name"] == "visible" and r["add"]["top"] < 100, msg
    refute r["folded"], msg
    assert out["record 1024"]["select"] == 0
  end

  test "one search icon on phones: the list's search, with a switch to everywhere" do
    assert %{"errors" => [], "out" => out} = run_in_chrome()

    for width <- [360, 430] do
      r = out["one #{width}"]
      msg = "#{width}: #{inspect(r)}"

      # the shell's icon is the only one; the list's own room goes to the title
      assert r["icon"] and r["own"] == "0", msg
      assert r["filters"]["right"] == width - 16, msg

      # it opens the list's search, which says so, with the switch in the tabs' place
      refute r["all"], msg
      assert r["focused"] and r["hinted"] and r["hint"] == "Search orders", msg
      assert r["name"] == ~s("All of Atlas"), msg
      refute r["tabs"], msg
      assert r["scope"]["height"] == 44 and r["scope"]["width"] == width - 32, msg

      # no match: everywhere is the next step, once there are words
      refute r["emptyBefore"], msg
      assert r["empty"], msg

      # everywhere, with the words, and the switch where it was
      assert r["over"] and r["back"] == "Orders", msg
      assert r["overBox"] == r["box"]["top"], msg
      # room above the box for its focus ring, which the dialog's edge would cut off
      assert r["overTop"] == r["box"]["top"] - 4, msg
      assert r["overScope"] == r["scope"], msg
      assert r["carried"] and r["fromEmpty"] and r["ended"], msg

      # a page with nothing to search goes straight there
      assert r["elsewhere"] == [true, "", false], msg
    end

    # a wide window keeps both, and no switch
    r = out["one 1024"]
    assert r["all"] and r["own"] == "1" and not r["scope"], inspect(r)
  end
end
