defmodule ShadcnDaisyui.JS.CalendarHeaderBrowserTest do
  # The calendar's header in headless Chrome with only the theme CSS and JS
  # (same harness as the other *_browser_test files) and no Tailwind
  # utilities: an app scans only the package's lib for classes, so the header
  # can't lean on utilities written in the JS. Every calendar - <.calendar>,
  # <.date_picker> in a dialog, <.date_range> and
  # <.range_calendar> with two months - has its previous arrow on the left
  # and its next arrow on the right, both on the line of the month and year,
  # the month centred between them.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component

  import ShadcnDaisyui.Components,
    only: [calendar: 1, date_picker: 1, date_range: 1, range_calendar: 1]

  import ShadcnDaisyui.Components.Overlay, only: [dialog: 1]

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

  # stand-ins for daisyUI's .btn and .modal only: no Tailwind utilities (the
  # layers in Tailwind's order, so the theme's utilities beat the stand-ins)
  @base """
  @layer base {
    *, ::before, ::after { box-sizing: border-box; } body { margin: 0; padding: 24px; font: 14px/20px sans-serif; }
    button { font: inherit; background: none; border: 0; padding: 0; }
    [hidden] { display: none !important; }
    .btn { display: inline-flex; align-items: center; justify-content: center; height: 2.25rem; padding-inline: 1rem; }
    dialog.modal { padding: 0; border: 0; max-width: none; max-height: none; background: transparent; }
    dialog.modal[open] { display: grid; place-items: center; position: fixed; inset: 0; width: 100%; height: 100%; margin: 0; }
    .modal-box { width: 32rem; max-height: calc(100vh - 5em); overflow-y: auto; padding: 24px; }
    .modal-backdrop { display: none; }
  }
  """

  defp render(template), do: template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  defp body do
    assigns = %{}

    render(~H"""
    <div style="display: flex; gap: 48px; align-items: flex-start">
      <.calendar id="cal" />
      <.range_calendar id="rc" months={2} start="2026-12-08" end="2026-12-12" />
      <.date_range id="dr" start="2026-12-08" end="2026-12-12" />
    </div>
    <.dialog id="add-project">
      <:title>Add project</:title>
      <.date_picker id="target" name="project[target_on]" value={nil} placeholder="Not set" full_width />
    </.dialog>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    page = """
    <!doctype html>
    <html data-theme="shadcn" lang="en-US">
    <head><meta charset="utf-8"><style>@layer theme, base, components, utilities; #{css} #{@base}</style></head>
    <body>
    #{body()}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    #{js}
    const $ = (id) => document.getElementById(id)
    const mount = (name, el) => Object.assign(Object.create(Hooks[name]), { el }).mounted()
    mount("ShadcnCalendar", $("cal"))
    mount("ShadcnRangeCalendar", $("rc"))
    mount("ShadcnDateRange", $("dr"))
    mount("ShadcnDatePicker", $("target"))
    const frame = () => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))

    // the arrows against the month line: per calendar, each arrow's centre
    // height minus the caption's, and which side of the captions it's on
    const header = (root) => {
      const box = (el) => el.getBoundingClientRect()
      const prev = box(root.querySelector('[aria-label="Previous month"]'))
      const next = box(root.querySelector('[aria-label="Next month"]'))
      const caps = [...root.querySelectorAll(".cal-caption")].map(box)
      const grids = [...root.querySelectorAll(".cal-grid")].map(box)
      const mid = (b) => b.top + b.height / 2
      return {
        months: caps.length,
        arrow_size: [prev.width, prev.height, next.width, next.height],
        prev_dy: Math.round(mid(prev) - mid(caps[0])),
        next_dy: Math.round(mid(next) - mid(caps[caps.length - 1])),
        prev_left_of_month: prev.right <= caps[0].left + caps[0].width / 2 - 40,
        next_right_of_month: next.left >= caps[caps.length - 1].left + caps[caps.length - 1].width / 2 + 40,
        prev_at_grid_start: Math.round(prev.left - grids[0].left),
        next_at_grid_end: Math.round(grids[grids.length - 1].right - next.right),
        // the month and year centred over its grid
        caption_centred: caps.every((c, i) => Math.abs(mid({ top: c.left, height: c.width }) - mid({ top: grids[i].left, height: grids[i].width })) < 1),
        caption_above_grid: caps.every((c, i) => c.bottom <= grids[i].top),
      }
    }

    const r = {}
    r.calendar = header($("cal"))
    r.range_calendar = header($("rc"))
    $("dr").querySelector("[data-daterange-trigger]").click()
    await frame()
    r.date_range = header($("dr"))
    document.body.click()
    $("add-project").showModal()
    $("target").querySelector("[data-datepicker-trigger]").click()
    await frame()
    r.date_picker_in_dialog = header($("target"))
    // a click on an arrow moves the month and keeps the layout
    const cap = () => $("target").querySelector(".cal-caption").textContent
    const before = cap()
    $("target").querySelector('[aria-label="Next month"]').click()
    r.next_moves = before !== cap()
    r.after_next = header($("target"))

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

  for name <- ~w(calendar range_calendar date_range date_picker_in_dialog after_next) do
    test "#{name}: the arrows sit on the month's line, one each side", %{r: r} do
      h = r[unquote(name)]
      assert h["arrow_size"] == [32, 32, 32, 32]
      assert h["prev_dy"] == 0
      assert h["next_dy"] == 0
      assert h["prev_left_of_month"]
      assert h["next_right_of_month"]
      assert h["prev_at_grid_start"] == 0
      assert h["next_at_grid_end"] == 0
      assert h["caption_centred"]
      assert h["caption_above_grid"]
    end
  end

  test "two-month calendars show both months", %{r: r} do
    assert r["range_calendar"]["months"] == 2
    assert r["date_range"]["months"] == 2
    assert r["calendar"]["months"] == 1
  end

  test "the next arrow moves the month", %{r: r} do
    assert r["next_moves"]
  end
end
