defmodule ShadcnDaisyui.JS.DatePickerBrowserTest do
  # A form-bound <.date_picker> in headless Chrome with the real theme CSS and
  # JS (same harness as the other *_browser_test files): a pick posts an ISO
  # date and fires input + change, Clear posts "", min / max days can't be
  # picked, and LiveView patches (morphdom, keeping elements and skipping
  # phx-update="ignore" children, then updated()) keep the open popover and
  # the pick, while a changed server value wins.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components, only: [date_picker: 1]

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
  @external_resource Path.join(@root, "priv/static/shadcn-daisyui.js")

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp due(value) do
    assigns = %{value: value}

    render(~H"""
    <.date_picker
      id="due"
      name="task[due_on]"
      value={@value}
      min="2026-10-02"
      max="2026-10-28"
      placeholder="Not set"
    />
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    templates =
      [
        {"due-04", due(~D[2026-10-04])},
        {"due-15", due("2026-10-15")},
        {"due-20", due("2026-10-20")},
        {"due-blank", due(nil)}
      ]
      |> Enum.map_join("\n", fn {k, v} -> ~s(<template id="tpl-#{k}">#{v}</template>) end)

    page = """
    <!doctype html>
    <html data-theme="shadcn" lang="en-US">
    <head><meta charset="utf-8"><style>#{css} .hidden { display: none; }</style></head>
    <body>
    <form id="f">#{due(~D[2026-10-04])}</form>
    #{templates}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    #{js}
    const $ = (id) => document.getElementById(id)
    const el = $("due")
    const hook = Object.assign(Object.create(Hooks.ShadcnDatePicker), { el })
    hook.mounted()
    const morph = (from, to) => {
      if (from.nodeType === 3) { if (from.data !== to.data) from.data = to.data; return }
      for (const a of [...from.attributes]) if (!to.hasAttribute(a.name)) from.removeAttribute(a.name)
      for (const a of [...to.attributes]) if (from.getAttribute(a.name) !== a.value) from.setAttribute(a.name, a.value)
      if (from.getAttribute("phx-update") === "ignore") return
      if (from.tagName === "INPUT" && from.value !== to.value) from.value = to.value
      const fc = [...from.childNodes], tc = [...to.childNodes]
      if (fc.length !== tc.length || fc.some((n, i) => n.nodeType !== tc[i].nodeType || n.nodeName !== tc[i].nodeName)) {
        from.replaceChildren(...tc.map((n) => n.cloneNode(true)))
        return
      }
      fc.forEach((n, i) => morph(n, tc[i]))
    }
    const patch = (tpl) => { morph(el, $("tpl-" + tpl).content.firstElementChild); hook.updated() }
    const q = (s) => el.querySelector(s)
    const open = () => !q("[data-datepicker-panel]").classList.contains("hidden")
    const day = (n) => [...el.querySelectorAll(".cal-day")].find((c) => c.textContent === String(n))
    const state = () => ({
      label: q("[data-datepicker-label]").textContent.trim(),
      input: q("[data-datepicker-input]").value,
      open: open(),
      clear: !q("[data-datepicker-footer]").hidden,
    })
    const changes = []
    $("f").addEventListener("input", (e) => changes.push("input:" + e.target.value))
    $("f").addEventListener("change", (e) => changes.push("change:" + e.target.value))
    const r = {}

    r.initial = state()
    r.selected_cell = day(4).getAttribute("aria-selected")
    q("[data-datepicker-trigger]").click()
    r.opened = state()
    // an unrelated re-render while open keeps it open
    patch("due-04")
    r.open_after_patch = state()
    // outside min / max: shown, not pickable
    r.disabled = [1, 2, 28, 29].map((n) => day(n).getAttribute("aria-disabled"))
    day(1).click()
    r.after_disabled_click = { ...state(), changes: [...changes] }
    // a pick posts the ISO date, closes, and survives a stale re-render
    day(15).click()
    r.picked = { ...state(), changes: [...changes] }
    patch("due-04")
    r.stale = state()
    patch("due-15")
    r.echo = state()
    // the server changes it (a reset after save): the server wins
    patch("due-20")
    r.server = { ...state(), selected: day(20).getAttribute("aria-selected") }
    // Clear posts ""
    q("[data-datepicker-trigger]").click()
    changes.length = 0
    q("[data-datepicker-clear]").click()
    r.cleared = { ...state(), changes: [...changes], selected: el.querySelectorAll('.cal-day[aria-selected="true"]').length }
    patch("due-blank")
    r.blank_echo = state()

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

  test "shows the server's date and keeps the popover open across a patch", %{r: r} do
    assert r["initial"] == %{
             "label" => "October 4, 2026",
             "input" => "2026-10-04",
             "open" => false,
             "clear" => true
           }

    assert r["selected_cell"] == "true"
    assert r["opened"]["open"]
    assert r["open_after_patch"]["open"]
  end

  test "days outside min / max can't be picked", %{r: r} do
    assert r["disabled"] == ["true", nil, nil, "true"]
    assert r["after_disabled_click"]["input"] == "2026-10-04"
    assert r["after_disabled_click"]["changes"] == []
  end

  test "a pick posts an ISO date with input + change and survives re-renders", %{r: r} do
    assert r["picked"] == %{
             "label" => "October 15, 2026",
             "input" => "2026-10-15",
             "open" => false,
             "clear" => true,
             "changes" => ["input:2026-10-15", "change:2026-10-15"]
           }

    assert r["stale"]["input"] == "2026-10-15"
    assert r["echo"]["input"] == "2026-10-15"
  end

  test "a changed server value wins", %{r: r} do
    assert r["server"] == %{
             "label" => "October 20, 2026",
             "input" => "2026-10-20",
             "open" => false,
             "clear" => true,
             "selected" => "true"
           }
  end

  test "Clear posts an empty value and shows the placeholder", %{r: r} do
    assert r["cleared"] == %{
             "label" => "Not set",
             "input" => "",
             "open" => false,
             "clear" => false,
             "changes" => ["input:", "change:"],
             "selected" => 0
           }

    assert r["blank_echo"]["input"] == ""
    assert r["blank_echo"]["label"] == "Not set"
  end
end
