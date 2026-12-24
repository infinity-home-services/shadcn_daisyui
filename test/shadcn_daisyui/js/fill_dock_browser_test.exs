defmodule ShadcnDaisyui.JS.FillDockBrowserTest do
  # A `fill` page's card in <.app_shell> on a phone, in headless Chrome with
  # the real theme CSS (same harness as the other *_browser_test files), each
  # width an iframe (its own viewport, so the media queries apply): the card
  # runs down to the dock with no strip of page between them, and its last row
  # still scrolls clear of the dock. A page that scrolls as a whole, and a chat
  # page (its composer sits at the bottom), keep the room above the dock; a
  # composer inside a card doesn't count. Wider screens are as they were.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Shell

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

  @widths [375, 430, 700, 1024]
  @pages ~w(list card_composer chat scrolls)

  # the bits of Tailwind and daisyUI the layout depends on
  @base """
  *, ::before, ::after { box-sizing: border-box; } body { margin: 0; } p { margin: 0; }
  .dock { position: fixed; inset-inline: 0; bottom: 0; height: calc(4rem + env(safe-area-inset-bottom)); }
  .fills { display: flex; flex-direction: column; flex: 1 1 0%; min-height: 0; overflow: hidden; }
  .rows { flex: 1 1 0%; min-height: 0; overflow-y: auto; }
  .row { height: 48px; }
  """

  @nav [
    %{
      label: nil,
      items: [%{id: "orders", label: "Orders", path: "#orders", icon: "hero-document"}]
    }
  ]

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp shell(page) do
    assigns = %{nav: @nav, page: page}

    render(~H"""
    <.app_shell
      nav={@nav}
      active="orders"
      person={%{name: "Pat Lee", email: "pat@example.com"}}
      wide
      fill={@page != "scrolls"}
    >
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      <div class={["card", @page != "scrolls" && "fills"]}>
        <div class="rows">
          <div :for={n <- 1..40} class="row">Row {n}</div>
          <div :if={@page == "card_composer"} data-slot="prompt-input">Write a comment</div>
        </div>
      </div>
      <div :if={@page == "chat"} data-slot="prompt-input">Ask a question</div>
    </.app_shell>
    """)
  end

  defp frame(page) do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))

    ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head><body>#{shell(page)}</body></html>)
  end

  defp run_in_chrome do
    sources =
      Enum.map_join(@pages, "\n", fn page ->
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
    for (const page of #{JSON.encode!(@pages)}) for (const width of #{JSON.encode!(@widths)}) {
      const frame = document.createElement("iframe")
      frame.style.cssText = `width: ${width}px; height: 800px; border: 0`
      const loaded = new Promise((r) => { frame.onload = r })
      frame.srcdoc = document.getElementById(page).textContent
      document.body.append(frame)
      await loaded
      const d = frame.contentDocument
      const dock = d.querySelector(".app-shell-dock")
      const shown = dock.offsetHeight > 0
      const edge = shown ? dock.getBoundingClientRect().top : frame.contentWindow.innerHeight
      const rows = d.querySelector(".rows")
      const main = d.querySelector(".app-shell-main")
      rows.scrollTop = rows.scrollHeight
      main.scrollTop = main.scrollHeight
      out[`${page} ${width}`] = {
        dock: shown,
        gap: Math.round(edge - d.querySelector(".card").getBoundingClientRect().bottom),
        last_row: Math.round(edge - rows.lastElementChild.getBoundingClientRect().bottom),
        padding: frame.contentWindow.getComputedStyle(main).paddingBottom,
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

  test "a fill page's card reaches the dock on a phone, its last row clear of it" do
    assert %{"errors" => [], "out" => out} = run_in_chrome()

    for page <- ~w(list card_composer), width <- [375, 430] do
      r = out["#{page} #{width}"]
      assert r["dock"], inspect(out)
      # the card's bottom line lies under the dock's top line
      assert r["gap"] == -1, "#{page} #{width}: #{inspect(r)}"
      assert r["last_row"] >= -1, "#{page} #{width}: #{inspect(r)}"
    end

    # the room above the dock stays where the page scrolls, or its composer is there
    for page <- ~w(chat scrolls),
        width <- [375, 430],
        do: assert(out["#{page} #{width}"]["padding"] == "96px", inspect(out))

    # wider screens, with the dock and with the sidebar, are as they were
    for page <- @pages do
      assert out["#{page} 700"]["padding"] == "96px", inspect(out)
      refute out["#{page} 1024"]["dock"], inspect(out)
      assert out["#{page} 1024"]["padding"] == "24px", inspect(out)
    end
  end
end
