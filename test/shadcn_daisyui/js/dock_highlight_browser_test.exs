defmodule ShadcnDaisyui.JS.DockHighlightBrowserTest do
  # The highlight in <.app_shell>'s dock, in headless Chrome with the real theme
  # CSS and JS, in a phone-wide iframe: it sits under the current page's button,
  # a finger lifts it and carries it, letting go presses the button under it, a
  # dialog's closing sends it back, a new page's dock picks it up, and a
  # disabled button never takes it.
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

  @base """
  *, ::before, ::after { box-sizing: border-box; } body { margin: 0; }
  .dock { display: flex; }
  .dock > * { display: flex; flex-direction: column; align-items: center; justify-content: center; }
  .size-5 { width: 20px; height: 20px; }
  """

  @nav [
    %{
      label: nil,
      items: [%{id: "orders", label: "Orders", path: "#orders", icon: "hero-document"}]
    }
  ]

  defp shell do
    assigns = %{nav: @nav}

    ~H"""
    <.app_shell
      nav={@nav}
      active="calendar"
      search="search"
      home={%{"phx-click": "home"}}
      calendar={%{"phx-click": "calendar", active: true}}
      chat={%{disabled: true, tip: "Coming soon"}}
      notifications={%{"phx-click": "bell", unread: 2}}
      person={%{name: "Pat Lee", email: "pat@example.com"}}
    >
      <:header><.app_shell_heading icon="hero-cube" title="Acme" /></:header>
      Page
    </.app_shell>
    <dialog id="search">Search</dialog>
    """
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
  end

  @checks """
  const out = {}
  const errors = []
  const wait = (ms) => new Promise((r) => setTimeout(r, ms))
  const q = (s) => document.querySelector(s)
  const at = () => {
    const el = q(".app-shell-dock-highlight"), r = el.getBoundingClientRect()
    const under = [...document.querySelectorAll(".app-shell-dock > button")].find((b) => {
      const o = b.getBoundingClientRect()
      return Math.abs(o.x - r.x) < 1.5 && Math.abs(o.width - r.width) < 1.5
    })
    return { on: el.hasAttribute("data-on"), under: under && under.id, filled: [...document.querySelectorAll(".dock-icon-solid")].filter((i) => getComputedStyle(i).opacity === "1").map((i) => i.closest("button").id) }
  }
  const mid = (id) => { const r = q("#" + id).getBoundingClientRect(); return r.x + r.width / 2 }
  const send = (type, id, x) => q("#" + id).dispatchEvent(new PointerEvent(type, { bubbles: true, isPrimary: true, pointerId: 1, button: 0, clientX: x, clientY: q("#bottom-bar").getBoundingClientRect().y + 30 }))
  const pressed = []
  document.addEventListener("click", (e) => { const b = e.target.closest(".app-shell-dock > button"); if (b) pressed.push(b.id) })
  const lift = () => Number(q(".app-shell-dock-highlight").style.getPropertyValue("--dock-lift"))
  try {
    await wait(100)
    out.start = at()
    send("pointerdown", "calendar-open-phone", mid("calendar-open-phone"))
    for (let i = 1; i <= 10; i++) { send("pointermove", "calendar-open-phone", mid("calendar-open-phone") + (mid("home-open-phone") - mid("calendar-open-phone")) * i / 10); await wait(16) }
    await wait(500)
    out.lift = lift()
    out.dragged = at()
    send("pointerup", "calendar-open-phone", mid("home-open-phone"))
    out.pressed = [...pressed]
    await wait(1500)
    out.nothing_opened = at()
    q("#search").showModal()
    q("#bar-menu").click()
    await wait(900)
    out.search = at()
    q("#search").close()
    await wait(900)
    out.closed = at()
    q("#chat-open-phone").click()
    await wait(900)
    out.disabled = at()
    // a page loads: its dock replaces this one while the highlight is moving
    q("#home-open-phone").click()
    window.dispatchEvent(new CustomEvent("phx:page-loading-start", { detail: { kind: "redirect" } }))
    await wait(60)
    const next = q("#bottom-bar").cloneNode(true)
    next.querySelectorAll("[data-under]").forEach((b) => b.removeAttribute("data-under"))
    next.querySelector(".dock-active").classList.remove("dock-active")
    next.querySelector("#home-open-phone").classList.add("dock-active")
    const mark = next.querySelector(".app-shell-dock-highlight")
    mark.removeAttribute("style"); mark.removeAttribute("data-on"); mark.removeAttribute("data-ready")
    q("#bottom-bar").replaceWith(next)
    await wait(0)
    out.swapped_on = Number(getComputedStyle(q(".app-shell-dock-highlight")).opacity)
    window.dispatchEvent(new CustomEvent("phx:page-loading-stop"))
    await wait(900)
    out.landed = at()
    // a page with no button of its own there: one slides in, the others make room
    const was = mid("home-open-phone")
    const other = q("#bottom-bar").cloneNode(true)
    other.querySelector(".dock-active").classList.remove("dock-active")
    const more = other.querySelector("#calendar-open-phone").cloneNode(true)
    more.id = "page-open-phone"; more.classList.add("dock-active")
    other.querySelector(".app-shell-dock").append(more)
    q("#bottom-bar").replaceWith(other)
    window.dispatchEvent(new CustomEvent("phx:page-loading-stop"))
    await wait(0)
    out.sliding = [...document.querySelectorAll(".app-shell-dock > button")].filter((b) => b.getAnimations().length).map((b) => b.id)
    out.from = Math.abs(mid("home-open-phone") - was)
    await wait(1200)
    out.page = at()
    out.moved = was - mid("home-open-phone")
  } catch (e) { errors.push(String(e && e.stack || e)) }
  parent.__result = JSON.stringify({ errors, out })
  """

  test "the highlight follows a finger and the page" do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    frame =
      ~s(<!doctype html><html data-theme="shadcn"><head><meta charset="utf-8"><style>#{@base}#{css}</style></head>) <>
        ~s(<body>#{shell()}<script type="module">#{js}</script><script type="module">#{@checks}</script></body></html>)

    html = """
    <!doctype html><html><head><meta charset="utf-8"></head><body>
    <script>
    const frame = document.createElement("iframe")
    frame.style.cssText = "width: 390px; height: 800px; border: 0"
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

    assert %{"errors" => [], "out" => out} = JSON.decode!(out)

    calendar = %{
      "on" => true,
      "under" => "calendar-open-phone",
      "filled" => ["calendar-open-phone"]
    }

    assert out["start"] == calendar
    assert out["lift"] > 0.9
    assert out["dragged"]["filled"] == ["home-open-phone"]
    assert out["pressed"] == ["home-open-phone"]
    assert out["nothing_opened"] == calendar
    # Menu is apart from the dock: the highlight stays on the page
    assert out["search"] == calendar
    assert out["closed"] == calendar
    assert out["disabled"] == calendar
    # there at once, not fading in
    assert out["swapped_on"] == 1
    assert out["landed"]["under"] == "home-open-phone"
    assert out["landed"]["filled"] == ["home-open-phone"]
    assert "page-open-phone" in out["sliding"] and "home-open-phone" in out["sliding"]
    # from where it was, not jumping to its new place
    assert out["from"] < out["moved"]
    assert out["page"]["under"] == "page-open-phone"
  end
end
