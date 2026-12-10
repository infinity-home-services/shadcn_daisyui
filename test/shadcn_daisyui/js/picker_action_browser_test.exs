defmodule ShadcnDaisyui.JS.PickerActionBrowserTest do
  # A combobox's / select's `<:action>` row in headless Chrome with the real
  # theme CSS and JS (same harness as combobox_create_browser_test.exs): the
  # row sits below the list (outside the listbox, a button), stays while
  # searching, is reached by the arrow keys after the last option, and
  # choosing it (Enter or a click) closes the list, focuses the trigger and
  # runs the click (here an invoker command opening a dialog) without
  # changing the value. A disabled action is skipped.
  # Skipped when Node or Chrome/Chromium is missing (set CHROME to point at one).
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components, only: [combobox: 1, select: 1]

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

  defp pickers do
    assigns = %{}

    render(~H"""
    <form id="f">
      <.combobox id="labels" name="labels" multiple value={["bug"]} placeholder="Labels">
        <:option value="bug">Bug</:option>
        <:option value="docs">Documentation</:option>
        <:option value="ui">UI</:option>
        <:action icon="hero-cog-6-tooth" commandfor="manage" command="show-modal">
          Manage labels
        </:action>
      </.combobox>
      <.select id="status" name="status" value="todo">
        <:option value="todo">Todo</:option>
        <:option value="done">Done</:option>
        <:action disabled>Archive statuses</:action>
        <:action icon="hero-cog-6-tooth">Edit statuses</:action>
      </.select>
    </form>
    <dialog id="manage" class="modal">
      <div class="modal-box">Manage labels<form method="dialog"><button>Done</button></form></div>
    </dialog>
    """)
  end

  defp run_in_chrome do
    css = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.css"))
    js = File.read!(Path.join(@root, "priv/static/shadcn-daisyui.js"))

    page = """
    <!doctype html>
    <html data-theme="shadcn">
    <head><meta charset="utf-8"><style>#{css}</style></head>
    <body>
    #{pickers()}
    <script type="module">
    const errors = []
    window.addEventListener("error", (e) => errors.push(String(e.message)))
    #{js}
    for (const el of document.querySelectorAll("[phx-hook=ShadcnCombobox], [phx-hook=ShadcnSelect]")) {
      const hook = Object.assign(Object.create(Hooks[el.getAttribute("phx-hook")]), {
        el, pushEvent: () => {},
      })
      hook.mounted()
    }
    const $ = (id) => document.getElementById(id)
    const part = (id, p, name) => $(id).querySelector("[data-" + p + "-" + name + "]")
    const shown = (el) => !!el && !el.closest(".hidden")
    const type = (text) => {
      const s = part("labels", "combobox", "search")
      s.value = text
      s.dispatchEvent(new Event("input", { bubbles: true }))
    }
    const key = (el, k) => el.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true }))
    const search = () => part("labels", "combobox", "search")
    const action = $("labels").querySelector("[data-combobox-action]")
    const activeId = (el) => el.getAttribute("aria-activedescendant")
    const rows = () => [...$("labels").querySelectorAll("[role=option]")].filter(shown).map((r) => r.textContent.trim())
    const changes = []
    document.addEventListener("change", (e) => changes.push(e.target.name))
    const clicks = []
    document.addEventListener("click", (e) => {
      const a = e.target.closest("[data-combobox-action], [data-select-action]")
      if (a) clicks.push(a.textContent.trim())
    })
    const r = {}

    r.markup = {
      in_listbox: !!action.closest("[role=listbox]"),
      role: action.getAttribute("role"),
      tag: action.tagName,
      controls: search().getAttribute("aria-controls"),
      trigger_controls: part("labels", "combobox", "trigger").getAttribute("aria-controls"),
      below_list: !!(part("labels", "combobox", "list").compareDocumentPosition(action) & Node.DOCUMENT_POSITION_FOLLOWING),
    }

    part("labels", "combobox", "trigger").click()
    r.open = { action_shown: shown(action), active: activeId(search()) }
    key(search(), "ArrowDown"); key(search(), "ArrowDown")
    r.last_option = activeId(search())
    key(search(), "ArrowDown")
    r.on_action = { active: activeId(search()) === action.id, is_active: action.classList.contains("is-active") }
    key(search(), "ArrowDown")
    r.wrapped = activeId(search())

    type("zzz")
    r.no_match = {
      rows: rows(),
      empty: shown(part("labels", "combobox", "empty")),
      action_shown: shown(action),
      active: activeId(search()) === action.id,
    }
    type("doc")
    r.searching = { rows: rows(), action_shown: shown(action) }
    key(search(), "ArrowDown")
    r.searching.active = activeId(search()) === action.id

    key(search(), "Enter")
    r.entered = {
      open: shown(part("labels", "combobox", "panel")),
      focus_in_dialog: $("manage").contains(document.activeElement),
      clicks: [...clicks],
      changes: [...changes],
      values: [...$("labels").querySelectorAll("[data-combobox-value]")].map((i) => i.value),
      dialog_open: $("manage").open,
    }
    $("manage").close()
    // the dialog hands focus back to the trigger the action focused first
    r.entered.focus_back = document.activeElement === part("labels", "combobox", "trigger")

    part("labels", "combobox", "trigger").click()
    action.click()
    r.clicked = {
      open: shown(part("labels", "combobox", "panel")),
      clicks: [...clicks],
      changes: [...changes],
      dialog_open: $("manage").open,
    }
    $("manage").close()

    // select: the disabled action is skipped, the enabled one is reached
    clicks.length = 0
    const trig = part("status", "select", "trigger")
    trig.focus()
    key(trig, "ArrowDown")
    const acts = [...$("status").querySelectorAll("[data-select-action]")]
    key(trig, "ArrowDown")
    r.select = { last_option: activeId(trig) }
    key(trig, "ArrowDown")
    r.select.on_action = activeId(trig) === acts[1].id
    key(trig, "ArrowDown")
    r.select.wrapped = activeId(trig)
    key(trig, "ArrowUp")
    key(trig, "Enter")
    r.select.entered = {
      open: shown(part("status", "select", "panel")),
      clicks: [...clicks],
      value: part("status", "select", "input").value,
      disabled: acts[0].disabled,
    }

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

  test "the action is a button below the listbox, which the search box also controls", %{r: r} do
    assert r["markup"] == %{
             "in_listbox" => false,
             "role" => nil,
             "tag" => "BUTTON",
             "controls" => "labels-list labels-actions",
             "trigger_controls" => "labels-list labels-actions",
             "below_list" => true
           }
  end

  test "the arrow keys reach the action after the last option, then wrap", %{r: r} do
    assert r["open"]["action_shown"] == true
    assert r["open"]["active"] == "labels-list-opt-0"
    assert r["last_option"] == "labels-list-opt-2"
    assert r["on_action"] == %{"active" => true, "is_active" => true}
    assert r["wrapped"] == "labels-list-opt-0"
  end

  test "the action stays while searching, even when nothing matches", %{r: r} do
    assert r["no_match"] == %{
             "rows" => [],
             "empty" => true,
             "action_shown" => true,
             "active" => true
           }

    assert r["searching"] == %{
             "rows" => ["Documentation"],
             "action_shown" => true,
             "active" => true
           }
  end

  test "Enter on the action closes and runs it, focus returns to the trigger; the value stays", %{
    r: r
  } do
    assert r["entered"] == %{
             "open" => false,
             "focus_in_dialog" => true,
             "focus_back" => true,
             "clicks" => ["Manage labels"],
             "changes" => [],
             "values" => ["bug"],
             "dialog_open" => true
           }
  end

  test "a click on the action closes the list and runs it once", %{r: r} do
    assert r["clicked"] == %{
             "open" => false,
             "clicks" => ["Manage labels", "Manage labels"],
             "changes" => [],
             "dialog_open" => true
           }
  end

  test "select: a disabled action is skipped; Enter runs the other, the value stays", %{r: r} do
    s = r["select"]
    assert s["last_option"] == "status-list-opt-1"
    assert s["on_action"] == true
    assert s["wrapped"] == "status-list-opt-0"

    assert s["entered"] == %{
             "open" => false,
             "clicks" => ["Edit statuses"],
             "value" => "todo",
             "disabled" => true
           }
  end
end
