defmodule ShadcnDaisyui.JS.SafeAreaBrowserTest do
  # <.app_shell> on a phone on its side, in headless Chrome with the real theme
  # CSS and JS. Safari runs the page behind the camera's cutout: the sidebar's
  # fill goes to the screen's edge and its rows stay clear. Chrome on an iPhone
  # keeps the page clear itself and still reports the cutout: it's left once.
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
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")

  @nav [%{label: nil, items: [%{id: "home", label: "Home", path: "#", icon: "hero-home"}]}]

  defp shell do
    assigns = %{nav: @nav}

    ~H"""
    <.app_shell nav={@nav} active="home" person={%{name: "Pat Lee", email: "pat@example.com"}}>
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      Page
    </.app_shell>
    """
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
  end

  # An iPhone 430 x 932 on its side, its page `width` wide
  # with a mouse, so the sidebar; `touch` reads the theme as a phone's screen does
  defp measure(width, touch \\ false, browser \\ "") do
    css =
      @root
      |> Path.join("priv/static/shadcn-daisyui.css")
      |> File.read!()
      |> String.replace(~r/env\(safe-area-inset-(left|right), 0px\)/, "59px")
      |> then(&if(touch, do: String.replace(&1, "(pointer: coarse)", "(width > 0px)"), else: &1))

    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    frame = """
    <!doctype html><html data-theme="shadcn"><head><meta charset="utf-8">
    <style>*, ::before, ::after { box-sizing: border-box; } body { margin: 0; }#{css}</style>
    <script>
    Object.defineProperty(navigator, "userAgent", { value: "Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X)#{browser}" })
    Object.defineProperty(window, "screen", { value: { width: 430, height: 932 } })
    </script></head><body>#{shell()}<script type="module">#{js}</script><script type="module">
    await new Promise((r) => setTimeout(r, 100))
    const box = (s) => document.querySelector(s).getBoundingClientRect()
    parent.__result = JSON.stringify({
      sidebar: [box(".app-shell-sidebar").left, box(".app-shell-sidebar").width],
      fill: getComputedStyle(document.querySelector(".app-shell-sidebar")).boxShadow,
      rows: box("#nav-home").left,
      shown: [".app-shell-sidebar", ".app-shell-phone-header", ".app-shell-bottom"].map((s) => getComputedStyle(document.querySelector(s)).display !== "none"),
      dock: [box(".app-shell-bottom").left, window.innerWidth - box(".app-shell-bottom").right],
      main: window.innerWidth - box("#main").right,
      flagged: document.documentElement.hasAttribute("data-page-inset"),
      behind: getComputedStyle(document.documentElement).backgroundColor === getComputedStyle(document.querySelector(".app-shell-sidebar")).backgroundColor
    })
    </script></body></html>
    """

    html = """
    <!doctype html><html><head><meta charset="utf-8"></head><body><script>
    const frame = document.createElement("iframe")
    frame.style.cssText = "width: #{width}px; height: 400px; border: 0"
    frame.srcdoc = #{frame |> JSON.encode!() |> String.replace("</", "<\\/")}
    document.body.append(frame)
    </script></body></html>
    """

    dir = Path.join(System.tmp_dir!(), "sd-js-#{System.unique_integer([:positive])}")
    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf(dir) end)
    file = Path.join(dir, "page.html")
    File.write!(file, html)
    script = Path.join(@root, "test/support/chrome_eval.mjs")

    {out, 0} =
      ShadcnDaisyui.ChromeSlots.run(fn ->
        System.cmd(@node, [script, @chrome, file, Path.join(dir, "profile")])
      end)

    JSON.decode!(out)
  end

  test "behind the cutout: the sidebar's fill to the edge, its rows and the page clear of it" do
    r = measure(932)
    refute r["flagged"]
    assert r["sidebar"] == [59, 256]
    assert r["fill"] =~ "-59px 0px 0px 0px"
    assert r["rows"] >= 59
    assert r["main"] == 59
  end

  test "a page the browser already keeps clear of it leaves no room of its own" do
    r = measure(805)
    assert r["flagged"]
    assert r["sidebar"] == [0, 256]
    assert r["rows"] < 59
    assert r["main"] == 0
    # what shows beside the page looks like the sidebar
    assert r["behind"]
  end

  test "in Safari a new tab is narrow for a moment: that isn't a page kept clear" do
    safari = " AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1"
    r = measure(805, false, safari)
    refute r["flagged"]
    assert r["main"] == 59
  end

  test "a phone on its side gets the phone's top row and dock, clear of the cutout" do
    r = measure(932, true)
    assert r["shown"] == [false, true, true]
    assert r["dock"] == [75, 75]
    assert measure(932)["shown"] == [true, false, false]
  end
end
