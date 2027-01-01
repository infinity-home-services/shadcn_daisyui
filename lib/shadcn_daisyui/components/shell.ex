defmodule ShadcnDaisyui.Components.Shell do
  @moduledoc """
  The signed-in app shell: `app_shell/1`, `app_shell_heading/1` for the top
  of its sidebar, and `toggle_sidebar/1`.

  On wide screens (from 48rem) a sidebar that collapses to an icon rail; on
  phones a pinned top row, a bottom dock and a Menu sheet. `#main` is the
  page's one scroll region, and every page inside it starts with
  `<.page_header>` (from your app's `CoreComponents`). The theme toggle in its
  account menu is `ShadcnDaisyui.Components.theme_toggle/1`.

  The shell's behaviour lives in `shadcn-daisyui.js` (no hook needed): the
  `shadcn:toggle-sidebar` event and Cmd/Ctrl+B collapse the sidebar and
  remember it in localStorage (`shadcn:sidebar`), and the root layout's
  pre-paint script sets `data-sidebar` on `<html>` before first paint (see
  `mix shadcn_daisyui.install`). The sidebar's navigation (`#main-nav`) keeps
  its scroll position from page to page - across a LiveView navigation, which
  replaces the whole shell, and a full page load in the same tab
  (sessionStorage `shadcn:sidebar-scroll`) - restored before the new page
  paints, then scrolled just enough to show the active item if it's out of
  view.

  Imported by `use ShadcnDaisyui.Components`.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  @doc """
  Returns a `Phoenix.LiveView.JS` command that collapses or expands the
  `app_shell/1` sidebar (and remembers it).

      <button phx-click={toggle_sidebar()}>Toggle sidebar</button>
  """
  def toggle_sidebar(js \\ %JS{}), do: JS.dispatch(js, "shadcn:toggle-sidebar")

  @doc ~S"""
  The app shell for a signed-in app.

      <.app_shell
        nav={@nav}
        active="orders"
        search="search"
        environment="Staging"
        requests={%{navigate: ~p"/requests"}}
        help={%{"phx-click": show_modal("get-help")}}
        person={%{name: @current_user.name, email: @current_user.email}}
      >
        <:header>
          <.app_shell_heading id="app-heading" icon="hero-cube" title="Acme" subtitle="Operations" />
        </:header>
        <:phone_header>
          <span class="app-shell-tile"><.icon name="hero-cube" /></span>
          <span class="text-sm font-semibold">Acme</span>
        </:phone_header>
        <:footer_item
          id="whats-new-open"
          icon="hero-megaphone"
          label="What's new"
          position="below_requests"
          phx-click={show_modal("whats-new")}
        />
        <:account_item id="account" icon="hero-user-circle" navigate={~p"/account"}>Account</:account_item>
        <:account_item id="support" icon="hero-lifebuoy" soon divider>Support</:account_item>
        <:account_item
          id="sign-out"
          icon="hero-arrow-right-start-on-rectangle"
          href={~p"/sign-out"}
          method="delete"
          destructive
          divider
        >
          Sign out
        </:account_item>
        {@inner_content}
      </.app_shell>

      <.command id="search" label="Search" placeholder="Search pages">
        <:item :for={page <- pages} group="Pages" icon={page.icon} navigate={page.path}>{page.label}</:item>
      </.command>

  `nav` is the navigation as groups, in order:
  `[%{label: "Sales" | nil, items: [%{id: "orders", label: "Orders", path: "/orders", icon: "hero-shopping-cart"}]}]`
  `active` is the id of this page's
  item.

  **A count on an item**: `count: 7` on an item shows how many wait on its
  page ("Review queue 7"). Nothing shows at 0, when it's `nil` or when it's
  left out; above 99 it reads "99+". The open sidebar and the Menu sheet show
  it as a small pill at the row's end (the tab count's look); the rail keeps
  it quiet, a dot on the icon's corner (the phone's Menu button has the same
  dot while any item has a count), with the number in the rail's tooltip ("Review queue (7)"). The item's label says it ("Review
  queue, 7"). Assign a new count and the patch updates it in place. It's a
  count of work waiting, not an alert: for unread messages use
  `notifications` or `requests`.

  **Wide screens**: a 16rem sidebar that collapses to a 3rem icon rail
  (`data-sidebar="collapsed"` on `<html>`; the grab strip on its edge, the
  "Collapse sidebar" row and Cmd/Ctrl+B toggle it). From the top: the
  `:header` slot (use `app_shell_heading/1`, or the `app-shell-label` class on
  what the rail should hide), the search row when `search` names a command
  dialog (with the `calendar`, `chat` and `notifications` buttons beside it), the groups (small muted labels, the active item `aria-current`;
  they scroll, and keep their position from page to page), then the footer:
  `:footer_item`s, the `environment` badge, the `requests` row with the
  `help` button beside it, the `:footer_item`s with
  `position="below_requests"`, "Collapse sidebar" and the account menu
  (outlined like `app_shell_heading/1`; opens right of the sidebar,
  bottom-aligned). The rail hides the badge and keeps the rest in that
  order, the toggle as its Expand button.

  **Phones**: a top row, a bottom dock of pages and the Menu sheet with every
  page. The top row stays put while the page scrolls: `:phone_header` (a
  `<.command_menu>` there fills the row; put `app_shell_phone_title/1` in its
  trigger), then one group with Search, Notifications and Get help, each when
  the shell has it. The dock holds `home`, `calendar` and `chat`, the same for
  everyone, and the page shown when it's none of those (`active`, or
  `requests` with `active`): it slides in after them, under its `short` name
  when the nav item has one, with its `solid_icon` when the app's CSS has it.
  Menu is a button of its own right of the dock. It opens the sheet: the `more`
  groups, the `:footer_item`s, the `requests` row, the `below_requests` footer
  items, then the account section; it shows a dot while an item's `count` is
  above 0.

  All of it floats on glass, the dock above the home indicator: what scrolls
  behind shows through, blurred, and it's solid for people who ask for more
  contrast. The dock's highlight lifts under a finger, follows it along the dock
  and slides to the button it lets go on (`shadcn-daisyui.js`). A page header
  with no actions and nothing below its title scrolls away with the page, so
  the page shows through the top row too; one with either stays pinned under it.

  **Notifications** (opt-in): `notifications={%{navigate: ~p"/notifications",
  unread: @unread}}` puts a square bell button right of Search (which then
  fills the rest of the row and drops its ⌘K hint; the shortcut still works
  and the tooltip still names it), stacked under Search in the rail and beside
  Search in the top row on phones. `unread` above 0 shows a count
  pill on the button's corner ("99+" above 99) and the `hero-bell-alert`
  icon; the button's label says it ("Notifications, 3 unread"). Assign a new
  count and the patch updates it in place. It's a link (`navigate` / `patch`
  / `href`) or a button (`phx-click`, e.g. to open a sheet).

  **Calendar** (opt-in): `calendar={%{navigate: ~p"/appointments"}}` puts a
  Calendar button between Search and Notifications (`label`, default
  "Calendar"; `active: true` marks it the current page: it's filled like the
  selected sidebar item, with the solid calendar icon, on desktop, in the rail
  and on phones). With it the row is
  icon buttons of equal width: Search shows only its magnifying glass (the
  tooltip and label still name it and its shortcut), then Calendar, then the
  bell. The rail stacks them in that order, and on phones it's in the
  dock after Home. A link (`navigate` / `patch`
  / `href`) or a button (`phx-click`).

  **Chat** (opt-in): `chat={%{navigate: ~p"/chat", unread: @unread?}}` puts a
  Chat button between Calendar and Notifications (`label`, default "Chat";
  `active: true` marks it the current page, like Calendar's). `unread` true
  shows a dot on the button's corner, never a number (the chat's own list has
  those), and the label says it ("Chat, unread"). With it the row is icon
  buttons of equal width, as with Calendar. A link (`navigate` / `patch` /
  `href`) or a button (`phx-click`).

  **My requests and Get help** (opt-in, each on its own):
  `requests={%{navigate: ~p"/requests", unread: @unread_replies}}` puts a "My
  requests" row above "Collapse sidebar" (`label`, default "My requests";
  `icon`, default `hero-inbox`; `active: true` marks it the current page).
  `unread` above 0 shows the bell's count pill at the row's end (on the
  icon's corner in the rail, "99+" above 99) and the row's label says it
  ("My requests, 2 unread"). `help={%{"phx-click": show_modal("help")}}` puts
  a square Get help button (a question mark, styled like the bell) right of
  that row, stacked under it in the rail; on phones it's the last button in
  the top row, and My requests is a row in the Menu sheet. Both are links (`navigate` / `patch` / `href`) or buttons
  (`phx-click`); the app builds the dialog Get help opens. A `:footer_item`
  with `position="below_requests"` (What's new) goes right under the row, in
  the sidebar, the rail and the Menu sheet; without `requests` it takes the
  row's place, above "Collapse sidebar".

  **Account menu**: the person's photo or initials, name and email, then the
  `:account_item`s with the theme toggle closing their first section. An item
  is a link (`navigate` / `patch` / `href` + `method`) or a button
  (`phx-click`); `soon` marks one not built yet (muted, "Soon", no action),
  `divider` puts a line above it, `destructive` styles it destructive (sign
  out goes last). Rows are 32px in the menu, 44px in the Menu sheet.

  The person's picture: with `avatar` (an image URL) in `person`, the account
  button (in the sidebar and the rail), the menu's heading and the Menu
  sheet's heading draw an `avatar/1` of that photo at the initials' size
  (32px); without one (`nil`), the initials, as before. Pass `nil` when the
  person has no photo, rather than a URL that answers 404.

      person={%{name: @person.name, email: @person.email, avatar: ~p"/people/me/photo"}}

  **Main**: `#main` is the one scroll region. Narrow pages keep their
  content to a reading width (48rem) and the page header still spans the
  page; `wide` uses the full width (tables), `fill` makes the content fill the
  window so a table body inside it scrolls instead (on phones its card runs
  behind the dock, and a `<.data_table>`, a `<.table scroll>` or a scroll
  region of your own with the class `dock-scroll` ends with room to scroll
  clear of it). Dialogs (dialog, alert
  dialog, sheet, drawer, command) can sit anywhere in the page: the reading
  width never reaches them, so they open over the whole window.

  **Sidebar toggle in the account menu**: `collapse_row={false}` leaves the
  "Collapse sidebar" row out of the open sidebar (the collapsed rail keeps
  its Expand button, so the rail can always be opened again; Cmd/Ctrl+B and
  the grab strip work as before), and an account item with `sidebar_toggle`
  is the toggle in the account menu: "Collapse sidebar" or "Expand sidebar"
  as the sidebar is, with its ⌘B hint, and left out of the phone's Menu
  sheet (phones have no sidebar).

      <.app_shell nav={@nav} person={@person} collapse_row={false}>
        <:account_item id="account" icon="hero-user-circle" navigate={~p"/account"}>Account</:account_item>
        <:account_item id="sidebar" sidebar_toggle />
        …
      </.app_shell>

  Ids (one shell per page): `shell`, `sidebar`, `sidebar-rail`,
  `search-open`, `calendar-open`, `chat-open`, `notifications-open`, `notifications-badge`, `main-nav`,
  `nav-<id>` (its count `nav-count-<id>`), `environment-badge`, `requests-open`, `requests-badge`,
  `help-open`, `sidebar-toggle`, `user-menu` (items `user-menu-<id>`), `main`,
  `phone-header`, `search-open-phone`, `notifications-open-phone`,
  `notifications-badge-phone`, `help-open-phone`, `bottom-bar`, `home-open-phone`, `calendar-open-phone`,
  `chat-open-phone`, `page-open-phone`,
  `bar-menu`, `more-nav` (footer items `<id>-phone`, `requests-open-phone`,
  `requests-badge-phone`, account items `account-phone-<id>`).
  """
  attr(:nav, :list,
    required: true,
    doc:
      "groups: [%{label, items: [%{id, label, path, icon, count, short, solid_icon}]}] (`count` optional: how many wait, nothing at 0; `short` and `solid_icon` optional: the page's name and filled icon in the phone's dock)"
  )

  attr(:more, :list,
    default: nil,
    doc: "the groups the phone's Menu lists; defaults to `nav`"
  )

  attr(:active, :string, default: nil, doc: "the id of this page's navigation item")
  attr(:wide, :boolean, default: false, doc: "use the full content width (tables)")

  attr(:fill, :boolean,
    default: false,
    doc: "the content fills the window and a table body inside it scrolls"
  )

  attr(:search, :string,
    default: nil,
    doc: "the id of a `<.command>` dialog, or nil for no search"
  )

  attr(:search_shortcut, :any, default: "k", doc: "the search's Cmd/Ctrl letter (a hint), or nil")

  attr(:notifications, :map,
    default: nil,
    doc:
      "a notifications button beside search: `%{navigate: path, unread: n}` (or `patch` / `href` / `phx-click`; optional `label`, default \"Notifications\"); nil for none"
  )

  attr(:home, :map,
    default: nil,
    doc:
      "phones: the Home button that starts the dock: `%{navigate: path}` (or `patch` / `href`; optional `label`, default \"Home\", `active`); nil for none"
  )

  attr(:calendar, :map,
    default: nil,
    doc:
      "a Calendar button between search and notifications: `%{navigate: path}` (or `patch` / `href` / `phx-click`; optional `label`, default \"Calendar\", `active`); with it the row is icon buttons of equal width, Search's included; nil for none"
  )

  attr(:chat, :map,
    default: nil,
    doc:
      "a Chat button between calendar and notifications: `%{navigate: path, unread: true}` (or `patch` / `href` / `phx-click`; optional `label`, default \"Chat\", `active`; `unread` is a dot, not a number; `disabled: true` keeps the button in its place, dimmed, with no link or dot, and `tip: \"Coming soon\"` shows on hover, focus and tap); nil for none"
  )

  attr(:requests, :map,
    default: nil,
    doc:
      "a \"My requests\" row in the sidebar footer (above `below_requests` footer items and \"Collapse sidebar\") and in the Menu sheet: `%{navigate: path, unread: n}` (or `patch` / `href` / `phx-click`; optional `label`, default \"My requests\", `icon`, default \"hero-inbox\", `active`); nil for none"
  )

  attr(:help, :map,
    default: nil,
    doc:
      "a Get help button right of the My requests row and, on phones, the last button in the top row: `%{\"phx-click\": show_modal(\"help\")}` (or `navigate` / `patch` / `href`; optional `label`, default \"Get help\"); nil for none"
  )

  attr(:environment, :string,
    default: nil,
    doc: "badge text in the sidebar footer, e.g. \"Staging\""
  )

  attr(:collapse_row, :boolean,
    default: true,
    doc:
      "false leaves the \"Collapse sidebar\" row out of the open sidebar; the collapsed rail keeps its Expand button"
  )

  attr(:person, :map,
    required: true,
    doc: "the signed-in person: %{name, email}, and optionally avatar (a photo's URL)"
  )

  attr(:light_theme, :string, default: "shadcn", doc: "the theme toggle's light theme")
  attr(:dark_theme, :string, default: "shadcn-dark", doc: "the theme toggle's dark theme")
  attr(:class, :any, default: nil)
  attr(:rest, :global)

  slot(:header, doc: "the top of the sidebar; must read in the 3rem rail")

  slot(:phone_header,
    doc: "phones: the pinned top row, left of the Search, Notifications and Get help group"
  )

  slot :footer_item, doc: "a row in the sidebar footer and in the Menu sheet" do
    attr(:id, :string, doc: "the sidebar row's id; the Menu sheet row gets `<id>-phone`")
    attr(:icon, :string, required: true)
    attr(:label, :string, required: true)
    attr(:navigate, :any)
    attr(:patch, :any)
    attr(:href, :any)
    attr(:method, :string)
    attr(:"phx-click", :any)

    attr(:position, :string,
      values: ~w(top below_requests),
      doc:
        "where the row goes: \"top\" (the default: the footer's first rows) or \"below_requests\" (right under the My requests row; in the Menu sheet, after it)"
    )
  end

  slot :account_item, doc: "a row in the account menu and the Menu sheet's account section" do
    attr(:id, :string, doc: "ids `user-menu-<id>` (menu) and `account-phone-<id>` (sheet)")
    attr(:icon, :string)
    attr(:navigate, :any)
    attr(:patch, :any)
    attr(:href, :any)
    attr(:method, :string)
    attr(:"phx-click", :any)
    attr(:soon, :boolean, doc: "not built yet: muted, marked Soon, no action")
    attr(:divider, :boolean, doc: "a line above this item")
    attr(:destructive, :boolean, doc: "destructive styling (sign out)")

    attr(:sidebar_toggle, :boolean,
      doc:
        "the sidebar's collapse/expand toggle (self-closing: the shell words it); left out of the Menu sheet"
    )
  end

  slot(:inner_block, required: true)

  def app_shell(assigns) do
    more = assigns.more || assigns.nav

    assigns =
      assign(assigns,
        more_groups: more,
        menu: menu(more),
        home: home(assigns.home),
        page: page(more, assigns),
        top_items: Enum.reject(assigns.footer_item, &below_requests?/1),
        below_items: Enum.filter(assigns.footer_item, &below_requests?/1),
        sections: account_sections(assigns.account_item),
        phone_sections: assigns.account_item |> phone_account_items() |> account_sections(),
        kbd:
          assigns.search_shortcut not in [nil, ""] &&
            "⌘" <> String.upcase(assigns.search_shortcut),
        bell: notifications(assigns.notifications),
        calendar: calendar(assigns.calendar),
        chat: chat(assigns.chat),
        requests: requests(assigns.requests),
        help: help(assigns.help)
      )

    assigns =
      assign(assigns,
        dock?: !!(assigns.home || assigns.calendar || assigns.chat || assigns.page)
      )

    ~H"""
    <div id="shell" class={["app-shell", @class]} {@rest}>
      <aside id="sidebar" class="app-shell-sidebar">
        <button
          type="button"
          id="sidebar-rail"
          class="app-shell-rail"
          tabindex="-1"
          title="Collapse or expand the sidebar (Ctrl+B)"
          aria-label="Collapse or expand the sidebar"
          phx-click={toggle_sidebar()}
        >
        </button>
        <div class="app-shell-top">
          {render_slot(@header)}
          <.search_button :if={@search && !@bell && !@calendar && !@chat} search={@search} kbd={@kbd} hint />
          <div
            :if={@bell || @calendar || @chat}
            class="app-shell-search-row"
            data-icons={!!(@calendar || @chat)}
          >
            <.search_button
              :if={@search}
              search={@search}
              kbd={@kbd}
              hint={false}
              icon_only={!!(@calendar || @chat)}
            />
            <.shell_action
              :if={@calendar}
              item={@calendar.item}
              id="calendar-open"
              data-tip={@calendar.label}
              aria-label={@calendar.label}
              aria-current={@calendar.active && "page"}
              class="btn btn-outline btn-sm tooltip tooltip-right app-shell-calendar"
            >
              <span class={[calendar_icon(@calendar), "size-4 shrink-0"]} aria-hidden="true"></span>
            </.shell_action>
            <.shell_action
              :if={@chat}
              item={@chat.item}
              id="chat-open"
              data-tip={@chat.tip}
              aria-label={@chat.aria}
              aria-current={@chat.active && "page"}
              aria-disabled={@chat.disabled && "true"}
              class="btn btn-outline btn-sm tooltip tooltip-right app-shell-chat"
            >
              <span class={[chat_icon(@chat), "size-4 shrink-0"]} aria-hidden="true"></span>
              <span :if={@chat.unread} id="chat-dot" class="app-shell-unread" aria-hidden="true"></span>
            </.shell_action>
            <.shell_action
              :if={@bell}
              item={@bell.item}
              id="notifications-open"
              data-tip={@bell.tip}
              aria-label={@bell.aria}
              class="btn btn-outline btn-sm btn-square tooltip tooltip-right app-shell-notifications"
            >
              <span class={[@bell.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
              <span :if={@bell.count} id="notifications-badge" class="app-shell-count" aria-hidden="true">
                {@bell.count}
              </span>
            </.shell_action>
          </div>
        </div>

        <nav id="main-nav" aria-label="Main" class="app-shell-nav">
          <div :for={group <- @nav}>
            <div :if={group[:label]} class="app-shell-group-label">{group.label}</div>
            <ul>
              <li :for={item <- group.items}>
                <.link
                  id={"nav-" <> item.id}
                  navigate={item.path}
                  data-tip={item_tip(item)}
                  aria-label={item_aria(item)}
                  aria-current={item.id == @active && "page"}
                  class="tooltip tooltip-right app-shell-item"
                >
                  <span class={[item.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
                  <span class="app-shell-label">{item.label}</span>
                  <span
                    :if={item_count(item)}
                    id={"nav-count-" <> item.id}
                    class="tab-count app-shell-item-count"
                    aria-hidden="true"
                  >
                    {item_count(item)}
                  </span>
                </.link>
              </li>
            </ul>
          </div>
        </nav>

        <div class="app-shell-footer">
          <.footer_row :for={item <- @top_items} item={item} />
          <span
            :if={@environment}
            id="environment-badge"
            class="badge badge-secondary app-shell-label app-shell-badge"
          >
            {@environment}
          </span>
          <div :if={@requests || @help} class="app-shell-requests-row">
            <.shell_action
              :if={@requests}
              item={@requests.item}
              id="requests-open"
              data-tip={@requests.tip}
              aria-label={@requests.aria}
              aria-current={@requests.active && "page"}
              class="tooltip tooltip-right app-shell-item app-shell-requests"
            >
              <span class={[@requests.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
              <span class="app-shell-label app-shell-grow">{@requests.label}</span>
              <span :if={@requests.count} id="requests-badge" class="app-shell-count" aria-hidden="true">
                {@requests.count}
              </span>
            </.shell_action>
            <.shell_action
              :if={@help}
              item={@help.item}
              id="help-open"
              data-tip={@help.label}
              aria-label={@help.label}
              class="btn btn-outline btn-sm btn-square tooltip tooltip-right app-shell-help"
            >
              <span class="hero-question-mark-circle size-4 shrink-0" aria-hidden="true"></span>
            </.shell_action>
          </div>
          <.footer_row :for={item <- @below_items} item={item} />
          <button
            type="button"
            id="sidebar-toggle"
            data-tip="Expand sidebar (⌘B)"
            data-rail-only={!@collapse_row}
            class="tooltip tooltip-right app-shell-item"
            phx-click={toggle_sidebar()}
          >
            <.sidebar_icon />
            <span class="app-shell-label app-shell-grow">Collapse sidebar</span>
            <kbd class="kbd kbd-sm app-shell-label">⌘B</kbd>
          </button>
          <div id="user-menu" class="dropdown dropdown-right dropdown-end app-shell-account">
            <div tabindex="0" role="button" aria-label="Account menu" class="app-shell-account-trigger">
              <.initials name={@person[:name]} avatar={@person[:avatar]} />
              <.person name={@person[:name]} email={@person[:email]} class="app-shell-label" />
              <span
                class="hero-chevron-up-down size-4 shrink-0 app-shell-label app-shell-muted"
                aria-hidden="true"
              >
              </span>
            </div>
            <div tabindex="0" class="dropdown-content app-shell-menu">
              <div class="app-shell-person-heading">
                <.initials name={@person[:name]} avatar={@person[:avatar]} />
                <.person name={@person[:name]} email={@person[:email]} />
              </div>
              <div class="app-shell-sep"></div>
              <.account_rows
                sections={@sections}
                prefix="user-menu-"
                light={@light_theme}
                dark={@dark_theme}
              />
            </div>
          </div>
        </div>
      </aside>

      <div class="app-shell-content">
        <main id="main" class="app-shell-main">
          <div id="phone-header" class="app-shell-phone-header">
            <div class="app-shell-phone-edge" aria-hidden="true"></div>
            {render_slot(@phone_header)}
            <div :if={@search || @bell || @help} class="app-shell-phone-actions app-shell-glass">
              <button
                :if={@search}
                type="button"
                id="search-open-phone"
                aria-haspopup="dialog"
                aria-label="Search"
                phx-click={JS.dispatch("shadcn:show-dialog", to: "##{@search}")}
              >
                <span class="hero-magnifying-glass size-5" aria-hidden="true"></span>
              </button>
              <.shell_action
                :if={@bell}
                item={@bell.item}
                id="notifications-open-phone"
                aria-label={@bell.aria}
              >
                <span class={[@bell.icon, "size-5"]} aria-hidden="true"></span>
                <span
                  :if={@bell.count}
                  id="notifications-badge-phone"
                  class="app-shell-count"
                  aria-hidden="true"
                >
                  {@bell.count}
                </span>
              </.shell_action>
              <.shell_action
                :if={@help}
                item={@help.item}
                id="help-open-phone"
                aria-label={@help.label}
              >
                <span class="hero-question-mark-circle size-5" aria-hidden="true"></span>
              </.shell_action>
            </div>
          </div>
          <div class="app-shell-page" data-wide={@wide} data-fill={@fill}>
            {render_slot(@inner_block)}
          </div>
        </main>
      </div>

      <nav id="bottom-bar" aria-label="Main" class="app-shell-bottom">
        <div :if={@dock?} class="dock app-shell-dock app-shell-glass">
          <span
            id="bottom-bar-highlight"
            class="app-shell-dock-highlight"
            aria-hidden="true"
            phx-update="ignore"
          ></span>
          <.shell_action
            :if={@home}
            item={@home.item}
            id="home-open-phone"
            aria-current={@home.active && "page"}
            class={@home.active && "dock-active"}
          >
            <.dock_icon name="hero-home" solid="hero-home-solid" />
            <span class="dock-label">{@home.label}</span>
          </.shell_action>
          <.shell_action
            :if={@calendar}
            item={@calendar.item}
            id="calendar-open-phone"
            aria-label={@calendar.label}
            aria-current={@calendar.active && "page"}
            class={@calendar.active && "dock-active"}
          >
            <.dock_icon name="hero-calendar" solid="hero-calendar-solid" />
            <span class="dock-label">{@calendar.label}</span>
          </.shell_action>
          <.shell_action
            :if={@chat}
            item={@chat.item}
            id="chat-open-phone"
            data-tip={@chat.disabled && @chat.tip}
            aria-label={@chat.aria}
            aria-current={@chat.active && "page"}
            aria-disabled={@chat.disabled && "true"}
            class={[@chat.active && "dock-active", @chat.disabled && "tooltip tooltip-top"]}
          >
            <.dock_icon
              name="hero-chat-bubble-left-right"
              solid="hero-chat-bubble-left-right-solid"
            />
            <span
              :if={@chat.unread}
              id="chat-dot-phone"
              class="app-shell-unread"
              aria-hidden="true"
            ></span>
            <span class="dock-label">{@chat.label}</span>
          </.shell_action>
          <%!-- the page shown, when it's none of the above: it slides in beside them --%>
          <.shell_action
            :if={@page}
            item={@page.item}
            id="page-open-phone"
            aria-label={@page.aria}
            aria-current="page"
            class="dock-active app-shell-dock-page"
          >
            <.dock_icon name={@page.icon} solid={@page.solid_icon} />
            <span class="dock-label">{@page.label}</span>
          </.shell_action>
        </div>
        <button
          type="button"
          id="bar-menu"
          aria-haspopup="dialog"
          aria-label={@menu.aria}
          class="app-shell-dock-menu app-shell-glass"
          phx-click={JS.dispatch("shadcn:show-dialog", to: "#more-nav")}
        >
          <.dock_icon name="hero-squares-2x2" solid="hero-squares-2x2-solid" />
          <span :if={@menu.waiting} class="app-shell-dot" aria-hidden="true"></span>
          <span class="dock-label">Menu</span>
        </button>
      </nav>

      <dialog
        id="more-nav"
        class="drawer-bottom app-shell-more"
        aria-label="Menu"
        phx-mounted={JS.ignore_attributes(["open"])}
      >
        <div class="app-shell-handle" aria-hidden="true"></div>
        <div class="app-shell-more-body">
          <div :for={group <- @more_groups}>
            <div :if={group[:label]} class="app-shell-more-label">{group.label}</div>
            <.link
              :for={item <- group.items}
              navigate={item.path}
              aria-label={item_aria(item)}
              aria-current={item.id == @active && "page"}
              class="app-shell-sheet-row"
            >
              <span class={[item.icon, "size-5"]} aria-hidden="true"></span>
              <span class="app-shell-grow">{item.label}</span>
              <span :if={item_count(item)} class="tab-count" aria-hidden="true">
                {item_count(item)}
              </span>
            </.link>
          </div>
          <.sheet_footer_row :for={item <- @top_items} item={item} />
          <.shell_action
            :if={@requests}
            item={@requests.item}
            id="requests-open-phone"
            aria-label={@requests.aria}
            aria-current={@requests.active && "page"}
            class="app-shell-sheet-row"
          >
            <span class={[@requests.icon, "size-5"]} aria-hidden="true"></span>
            <span class="app-shell-grow">{@requests.label}</span>
            <span
              :if={@requests.count}
              id="requests-badge-phone"
              class="app-shell-count"
              aria-hidden="true"
            >
              {@requests.count}
            </span>
          </.shell_action>
          <.sheet_footer_row :for={item <- @below_items} item={item} />
          <div id="account-phone" class="app-shell-more-account">
            <div class="app-shell-person-heading">
              <.initials name={@person[:name]} avatar={@person[:avatar]} />
              <.person name={@person[:name]} email={@person[:email]} />
            </div>
            <div class="app-shell-sep"></div>
            <.account_rows
              sections={@phone_sections}
              prefix="account-phone-"
              light={@light_theme}
              dark={@dark_theme}
            />
          </div>
        </div>
      </dialog>
    </div>
    """
  end

  attr(:name, :string, required: true)
  attr(:solid, :string, required: true)

  # A dock button's icon, outlined and filled: the theme shows the filled one on
  # the button the highlight is over.
  defp dock_icon(assigns) do
    ~H"""
    <span class="dock-icon" aria-hidden="true">
      <span class={[@name, "dock-icon-outline size-5"]}></span>
      <span class={[@solid, "dock-icon-solid size-5"]}></span>
    </span>
    """
  end

  defp below_requests?(item), do: item[:position] == "below_requests"

  attr(:item, :map, required: true)

  # A `:footer_item` in the sidebar footer: an icon and label, its tooltip in the rail.
  defp footer_row(assigns) do
    ~H"""
    <.shell_action
      item={@item}
      id={@item[:id]}
      data-tip={@item.label}
      class="tooltip tooltip-right app-shell-item"
    >
      <span class={[@item.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
      <span class="app-shell-label">{@item.label}</span>
    </.shell_action>
    """
  end

  attr(:item, :map, required: true)

  # The same `:footer_item` as a row in the phone's Menu sheet.
  defp sheet_footer_row(assigns) do
    ~H"""
    <.shell_action
      item={@item}
      id={@item[:id] && @item[:id] <> "-phone"}
      class="app-shell-sheet-row"
    >
      <span class={[@item.icon, "size-5"]} aria-hidden="true"></span> {@item.label}
    </.shell_action>
    """
  end

  # Account items split into sections at each `divider` (a leading divider is
  # ignored: the person heading already has a line under it).
  defp account_sections(items) do
    Enum.chunk_while(
      items,
      [],
      fn item, acc ->
        if item[:divider] && acc != [],
          do: {:cont, Enum.reverse(acc), [item]},
          else: {:cont, [item | acc]}
      end,
      fn
        [] -> {:cont, []}
        acc -> {:cont, Enum.reverse(acc), []}
      end
    )
  end

  # The Menu sheet's account items: no sidebar toggle (phones have no
  # sidebar). A divider on a dropped toggle moves to the item after it.
  defp phone_account_items(items) do
    {kept, _divider} =
      Enum.reduce(items, {[], false}, fn item, {acc, divider} ->
        cond do
          item[:sidebar_toggle] -> {acc, divider || item[:divider] == true}
          divider -> {[Map.put(item, :divider, true) | acc], false}
          true -> {[item | acc], false}
        end
      end)

    Enum.reverse(kept)
  end

  attr(:sections, :list, required: true)
  attr(:prefix, :string, required: true)
  attr(:light, :string, required: true)
  attr(:dark, :string, required: true)

  # The account items, with the theme row closing the first section.
  defp account_rows(assigns) do
    assigns =
      assign(assigns,
        first: List.first(assigns.sections, []),
        rest: Enum.drop(assigns.sections, 1)
      )

    ~H"""
    <.account_row :for={item <- @first} item={item} prefix={@prefix} />
    <div class="app-shell-menu-row app-shell-theme-row">
      <span class="app-shell-theme-label">
        <span class="hero-swatch size-4" aria-hidden="true"></span> Theme
      </span>
      <ShadcnDaisyui.Components.theme_toggle light={@light} dark={@dark} />
    </div>
    <%= for section <- @rest do %>
      <div class="app-shell-sep"></div>
      <.account_row :for={item <- section} item={item} prefix={@prefix} />
    <% end %>
    """
  end

  attr(:item, :map, required: true)
  attr(:prefix, :string, required: true)

  defp account_row(%{item: %{soon: true}} = assigns) do
    ~H"""
    <div id={@item[:id] && @prefix <> @item.id} class="app-shell-menu-row" data-soon>
      <span :if={@item[:icon]} class={[@item.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
      <span class="app-shell-grow">{render_slot(@item)}</span>
      <span class="badge badge-outline">Soon</span>
    </div>
    """
  end

  defp account_row(%{item: %{sidebar_toggle: true}} = assigns) do
    ~H"""
    <button
      type="button"
      id={@item[:id] && @prefix <> @item.id}
      class="app-shell-menu-row"
      data-sidebar-toggle
      phx-click={toggle_sidebar()}
    >
      <span :if={@item[:icon]} class={[@item.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
      <.sidebar_icon :if={!@item[:icon]} />
      <span class="app-shell-grow app-shell-if-open">Collapse sidebar</span>
      <span class="app-shell-grow app-shell-if-collapsed">Expand sidebar</span>
      <kbd class="kbd kbd-sm">⌘B</kbd>
    </button>
    """
  end

  defp account_row(assigns) do
    ~H"""
    <.shell_action
      item={@item}
      id={@item[:id] && @prefix <> @item.id}
      class="app-shell-menu-row"
      data-variant={@item[:destructive] && "destructive"}
    >
      <span :if={@item[:icon]} class={[@item.icon, "size-4 shrink-0"]} aria-hidden="true"></span>
      {render_slot(@item)}
    </.shell_action>
    """
  end

  attr(:search, :string, required: true)
  attr(:kbd, :any, required: true)
  attr(:hint, :boolean, required: true, doc: "show the ⌘K hint (no room beside notifications)")
  attr(:icon_only, :boolean, default: false, doc: "the magnifying glass alone (beside Calendar)")

  # The sidebar's search button; the tooltip names the shortcut either way.
  defp search_button(assigns) do
    ~H"""
    <button
      type="button"
      id="search-open"
      class="btn btn-outline btn-sm tooltip tooltip-right app-shell-search"
      data-tip={if @kbd, do: "Search (#{@kbd})", else: "Search"}
      aria-label="Search"
      phx-click={JS.dispatch("shadcn:show-dialog", to: "##{@search}")}
    >
      <span class="hero-magnifying-glass size-4 shrink-0" aria-hidden="true"></span>
      <span :if={!@icon_only} class="app-shell-label app-shell-grow">Search</span>
      <kbd :if={@hint && @kbd} class="kbd kbd-sm app-shell-label">{@kbd}</kbd>
    </button>
    """
  end

  # The notifications button's parts: its action, icon, words and badge text.
  defp notifications(nil), do: nil

  defp notifications(%{} = n) do
    counted = counted(n, "Notifications")

    {icon, solid} =
      if counted.count,
        do: {"hero-bell-alert", "hero-bell-alert-solid"},
        else: {"hero-bell", "hero-bell-solid"}

    Map.merge(counted, %{icon: icon, solid_icon: solid})
  end

  # The Calendar button's parts.
  defp calendar(nil), do: nil

  defp calendar(%{} = c),
    do: %{item: c, label: c[:label] || "Calendar", active: c[:active] == true}

  # Solid while it's the current page, as an active nav icon is.
  defp calendar_icon(%{active: true}), do: "hero-calendar-solid"
  defp calendar_icon(_calendar), do: "hero-calendar"

  # The dock's Home button.
  defp home(nil), do: nil
  defp home(%{} = h), do: %{item: h, label: h[:label] || "Home", active: h[:active] == true}

  # The page shown, for the dock: one the Menu lists (or My requests) that has no
  # button of its own there. `short` is its name where there's little room.
  defp page(groups, assigns) do
    requests = assigns.requests || %{}
    own? = Enum.any?([assigns.home, assigns.calendar, assigns.chat], &(&1[:active] == true))
    item = groups |> Enum.flat_map(& &1.items) |> Enum.find(&(&1.id == assigns.active))

    cond do
      own? ->
        nil

      requests[:active] == true ->
        dock_page(requests, requests[:label] || "My requests", requests[:icon] || "hero-inbox")

      assigns.active && item ->
        item |> Map.put(:navigate, item.path) |> dock_page(item.label, item.icon)

      true ->
        nil
    end
  end

  defp dock_page(item, label, icon) do
    short = item[:short] || label

    %{
      item: item,
      label: short,
      icon: icon,
      solid_icon: item[:solid_icon] || icon,
      aria: if(short != label, do: label)
    }
  end

  # The phone's Menu button: a dot while work waits on a page it lists (an item's
  # `count`).
  defp menu(groups) do
    waiting = groups |> Enum.flat_map(& &1.items) |> Enum.any?(&item_count/1)
    %{waiting: waiting, aria: if(waiting, do: "Menu, work waiting")}
  end

  # The Chat button's parts: something unread is a dot and a word, not a number.
  # Disabled, it has nowhere to go and says nothing of what's unread. It stays
  # focusable (aria-disabled), so its tip, which says why, can be reached; the JS
  # shows the tip on a tap too.
  defp chat(nil), do: nil

  defp chat(%{disabled: true} = c) do
    label = c[:label] || "Chat"
    tip = c[:tip]

    %{
      item: %{},
      label: label,
      active: false,
      unread: false,
      disabled: true,
      aria: if(tip, do: "#{label}, #{tip}", else: label),
      tip: tip || label
    }
  end

  defp chat(%{} = c) do
    label = c[:label] || "Chat"
    unread = c[:unread] == true

    %{
      item: c,
      label: label,
      active: c[:active] == true,
      unread: unread,
      disabled: false,
      aria: if(unread, do: "#{label}, unread", else: label),
      tip: if(unread, do: "#{label} (unread)", else: label)
    }
  end

  defp chat_icon(%{active: true}), do: "hero-chat-bubble-left-right-solid"
  defp chat_icon(_chat), do: "hero-chat-bubble-left-right"

  # The My requests row's parts, counted like the bell.
  defp requests(nil), do: nil

  defp requests(%{} = r) do
    r
    |> counted("My requests")
    |> Map.merge(%{icon: r[:icon] || "hero-inbox", active: r[:active] == true})
  end

  # The Get help button's parts.
  defp help(nil), do: nil
  defp help(%{} = h), do: %{item: h, label: h[:label] || "Get help"}

  # A nav item's optional count (how many wait on its page): the pill's
  # text, the label that says it and the rail's tooltip. Nothing at 0.
  defp item_count(%{count: n}) when is_integer(n) and n > 99, do: "99+"
  defp item_count(%{count: n}) when is_integer(n) and n > 0, do: Integer.to_string(n)
  defp item_count(_item), do: nil

  defp item_aria(item), do: if(c = item_count(item), do: "#{item.label}, #{c}")

  defp item_tip(item),
    do: if(c = item_count(item), do: "#{item.label} (#{c})", else: item.label)

  # An action with an optional unread count: its words and badge text.
  defp counted(item, default_label) do
    unread = if is_integer(item[:unread]) and item[:unread] > 0, do: item[:unread], else: 0
    label = item[:label] || default_label

    %{
      item: item,
      label: label,
      count: unread > 0 && if(unread > 99, do: "99+", else: Integer.to_string(unread)),
      aria: if(unread > 0, do: "#{label}, #{unread} unread", else: label),
      tip: if(unread > 0, do: "#{label} (#{unread} unread)", else: label)
    }
  end

  attr(:item, :map, required: true, doc: "a slot entry with navigate/patch/href/method/phx-click")
  attr(:id, :string, default: nil)
  attr(:class, :any, default: nil)
  attr(:rest, :global)
  slot(:inner_block, required: true)

  # A footer or account row: a link when it goes somewhere, else a button.
  defp shell_action(assigns) do
    assigns = assign(assigns, :link, link_attrs(assigns.item))

    ~H"""
    <.link :if={@link != []} id={@id} class={@class} {@link} {@rest}>
      {render_slot(@inner_block)}
    </.link>
    <button
      :if={@link == []}
      type="button"
      id={@id}
      class={@class}
      phx-click={@item[:"phx-click"]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  defp link_attrs(item) do
    attrs =
      for key <- [:navigate, :patch, :href],
          value = item[key],
          value not in [nil, false],
          do: {key, value}

    cond do
      attrs == [] -> []
      item[:method] -> attrs ++ [method: item.method]
      true -> attrs
    end
  end

  attr(:name, :string, default: nil)
  attr(:avatar, :string, default: nil)

  # The person's photo at the initials' size (32px); the initials without one. The name is beside it (or the
  # button's label is), so the picture has no text of its own.
  defp initials(%{avatar: avatar} = assigns) when is_binary(avatar) and avatar != "" do
    ~H"""
    <ShadcnDaisyui.Components.Display.avatar
      src={@avatar}
      alt=""
      fallback={initials_of(@name)}
      class="size-8"
    />
    """
  end

  defp initials(assigns) do
    ~H"""
    <span class="app-shell-avatar">{initials_of(@name)}</span>
    """
  end

  defp initials_of(nil), do: "?"

  defp initials_of(name) do
    name
    |> String.split(~r/\s+/, trim: true)
    |> Enum.take(2)
    |> Enum.map_join(&String.first/1)
    |> String.upcase()
    |> case do
      "" -> "?"
      initials -> initials
    end
  end

  attr(:name, :string, default: nil)
  attr(:email, :string, default: nil)
  attr(:class, :any, default: nil)

  # Name over email (the email alone when there is no name).
  defp person(assigns) do
    ~H"""
    <span class={["app-shell-person", @class]}>
      <span class="app-shell-name">{@name || @email}</span>
      <span :if={@name && @email} class="app-shell-email">{@email}</span>
    </span>
    """
  end

  # A panel with its left side split off. Heroicons has no sidebar icon; this
  # matches its outline style.
  defp sidebar_icon(assigns) do
    ~H"""
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="1.5"
      stroke-linecap="round"
      stroke-linejoin="round"
      aria-hidden="true"
      class="size-4 shrink-0"
    >
      <rect x="3" y="4.5" width="18" height="15" rx="2.25" />
      <path d="M9 4.5v15" />
    </svg>
    """
  end

  @doc ~S"""
  The heading at the top of the `app_shell/1` sidebar: a tile, a title and a
  subtitle, bordered like shadcn's team switcher. In the collapsed rail only
  the tile shows, and `tip` becomes its tooltip.

      <:header>
        <.app_shell_heading id="app-heading" icon="hero-cube" title="Acme" subtitle="Operations" tip="Acme · Operations" />
      </:header>

  As the trigger of a searchable `<.command_menu>` (a switcher over a long
  list), render it as a button and point the menu at its id:

      <.app_shell_heading id="scope-trigger" as="button" icon="hero-building-office-2"
        title={@scope.name} subtitle={@scope.kind} tip={@scope.name} chevron />
      <.command_menu id="scope" trigger_id="scope-trigger" side="right" label="Switch location">…</.command_menu>

  As a short menu's trigger, pass `chevron` and the trigger attributes,
  inside your own `dropdown`:

      <div class="dropdown dropdown-right w-full">
        <.app_shell_heading tabindex="0" role="button" icon="hero-building-office-2"
          title={@team.name} subtitle={@location} tip={@label} chevron />
        <div tabindex="0" class="dropdown-content app-shell-menu w-64">…</div>
      </div>
  """
  attr(:icon, :string, required: true, doc: "heroicon in the tile, e.g. \"hero-cube\"")
  attr(:title, :string, required: true)
  attr(:subtitle, :string, default: nil)
  attr(:tip, :string, default: nil, doc: "tooltip in the collapsed rail")
  attr(:chevron, :boolean, default: false, doc: "a trailing up/down chevron (a menu trigger)")

  attr(:as, :string,
    default: "div",
    values: ~w(div button),
    doc: "\"button\": a button, e.g. a `<.command_menu trigger_id>` trigger"
  )

  attr(:class, :any, default: nil)
  attr(:rest, :global, include: ~w(tabindex role))

  def app_shell_heading(%{as: "button"} = assigns) do
    ~H"""
    <button
      type="button"
      class={["app-shell-heading", @tip && "tooltip tooltip-right", @class]}
      data-tip={@tip}
      {@rest}
    >
      <.heading_content icon={@icon} title={@title} subtitle={@subtitle} chevron={@chevron} />
    </button>
    """
  end

  def app_shell_heading(assigns) do
    ~H"""
    <div
      class={["app-shell-heading", @tip && "tooltip tooltip-right", @class]}
      data-tip={@tip}
      {@rest}
    >
      <.heading_content icon={@icon} title={@title} subtitle={@subtitle} chevron={@chevron} />
    </div>
    """
  end

  @doc ~S"""
  What the phone's top row says: an icon, a name and a muted line under it
  (a brand and its location), each on one line of its own.

      <:phone_header>
        <.command_menu id="scope-phone" label="Switch location">
          <:trigger><.app_shell_phone_title icon="hero-building-office-2" title={@brand} subtitle={@location} chevron /></:trigger>
          …
        </.command_menu>
      </:phone_header>

  With nothing to switch to, put it in `:phone_header` by itself, without
  `chevron`.
  """
  attr(:icon, :string, required: true)
  attr(:title, :string, required: true)
  attr(:subtitle, :string, default: nil)
  attr(:chevron, :boolean, default: false, doc: "it opens a menu")
  attr(:rest, :global)

  def app_shell_phone_title(assigns) do
    ~H"""
    <span class="app-shell-phone-title" {@rest}>
      <span class={[@icon, "size-4 shrink-0"]} aria-hidden="true"></span>
      <span class="app-shell-phone-title-text">
        <span>{@title}</span>
        <span :if={@subtitle}>{@subtitle}</span>
      </span>
      <span :if={@chevron} class="hero-chevron-down size-3.5 shrink-0" aria-hidden="true"></span>
    </span>
    """
  end

  attr(:icon, :string, required: true)
  attr(:title, :string, required: true)
  attr(:subtitle, :string, default: nil)
  attr(:chevron, :boolean, default: false)

  defp heading_content(assigns) do
    ~H"""
      <span class="app-shell-tile"><span class={[@icon, "size-4"]} aria-hidden="true"></span></span>
      <span class="app-shell-label app-shell-heading-text">
        <span class="app-shell-heading-title">{@title}</span>
        <span :if={@subtitle} class="app-shell-heading-subtitle">{@subtitle}</span>
      </span>
      <span
        :if={@chevron}
        class="hero-chevron-up-down size-4 shrink-0 app-shell-label app-shell-muted"
        aria-hidden="true"
      >
      </span>
    """
  end
end
