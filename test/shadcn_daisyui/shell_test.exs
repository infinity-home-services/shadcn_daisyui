defmodule ShadcnDaisyui.Components.ShellTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Shell

  alias Phoenix.LiveView.JS

  defp render(template) do
    template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()
  end

  defp count(html, substring) do
    html |> String.split(substring) |> length() |> Kernel.-(1)
  end

  # The part of the page between two ids' elements (sidebar, dock, Menu sheet…).
  defp section(html, from, to) do
    [_, rest] = String.split(html, ~s(id="#{from}"), parts: 2)
    [part | _] = String.split(rest, ~s(id="#{to}"), parts: 2)
    part
  end

  defp sidebar(html), do: section(html, "sidebar", "main")
  defp top_row(html), do: section(html, "phone-header", "page-content")
  defp dock(html), do: section(html, "bottom-bar", "more-nav")
  defp more(html), do: html |> String.split(~s(id="more-nav"), parts: 2) |> List.last()

  @nav [
    %{label: nil, items: [%{id: "home", label: "Home", path: "/", icon: "hero-home"}]},
    %{
      label: "Sales",
      items: [
        %{
          id: "orders",
          label: "Orders",
          path: "/orders",
          icon: "hero-shopping-cart"
        },
        %{id: "customers", label: "Customers", path: "/customers", icon: "hero-users"},
        %{id: "quotes", label: "Quotes", path: "/quotes", icon: "hero-document-text"}
      ]
    },
    %{
      label: "Settings",
      items: [
        %{id: "team", label: "Team", path: "/team", icon: "hero-user-group"},
        %{id: "billing", label: "Billing", path: "/billing", icon: "hero-credit-card"}
      ]
    }
  ]

  @person %{name: "Pat Lee", email: "pat@example.com"}

  defp shell(extra \\ %{}) do
    assigns = Map.merge(%{nav: @nav, person: @person, active: "orders", search: "search"}, extra)

    render(~H"""
    <.app_shell
      nav={@nav}
      more={assigns[:more]}
      home={assigns[:home]}
      active={@active}
      search={@search}
      calendar={assigns[:calendar]}
      chat={assigns[:chat]}
      notifications={assigns[:notifications]}
      requests={assigns[:requests]}
      help={assigns[:help]}
      environment={assigns[:environment]}
      wide={assigns[:wide] || false}
      fill={assigns[:fill] || false}
      person={@person}
    >
      <:header>
        <.app_shell_heading id="app-heading" icon="hero-cube" title="Acme" subtitle="Ops" />
      </:header>
      <:phone_header><span id="phone-title">Acme</span></:phone_header>
      <:footer_item
        id="whats-new-open"
        icon="hero-megaphone"
        label="What's new"
        phx-click={JS.dispatch("shadcn:show-dialog", to: "#whats-new")}
      />
      <:footer_item id="help" icon="hero-question-mark-circle" label="Help" href="/help" />
      <:account_item id="account" icon="hero-user-circle" navigate="/account">Account</:account_item>
      <:account_item id="notifications" icon="hero-bell" navigate="/notifications">
        Notifications
      </:account_item>
      <:account_item id="support" icon="hero-lifebuoy" soon divider>Support</:account_item>
      <:account_item id="feedback" icon="hero-chat-bubble-left-ellipsis" soon>Feedback</:account_item>
      <:account_item
        id="sign-out"
        icon="hero-arrow-right-start-on-rectangle"
        href="/sign-out"
        method="delete"
        destructive
        divider
      >
        Sign out
      </:account_item>
      <p id="page-content">Page content</p>
    </.app_shell>
    """)
  end

  describe "app_shell/1 sidebar" do
    test "renders the groups with their labels, in order, and every item" do
      html = sidebar(shell())

      assert html =~ ~s(<nav id="main-nav" aria-label="Main" class="app-shell-nav">)
      assert count(html, ~s(class="app-shell-group-label")) == 2
      assert html =~ ~r{<div class="app-shell-group-label">Sales</div>.*Settings}s

      for id <- ~w(home orders customers quotes team billing) do
        assert html =~ ~s(id="nav-#{id}")
      end

      assert html =~ ~r{<a href="/customers" data-phx-link="redirect"[^>]*id="nav-customers"}
      # the rail's tooltip is the label
      assert html =~
               ~r{id="nav-customers" class="tooltip tooltip-right app-shell-item" data-tip="Customers"}

      assert html =~ ~s(<span class="hero-users size-4 shrink-0" aria-hidden="true"></span>)
    end

    test "marks the active item, and only it" do
      html = sidebar(shell())

      assert count(html, ~s(aria-current="page")) == 1
      assert html =~ ~r{id="nav-orders"[^>]*aria-current="page"}
      refute html =~ ~r{id="nav-home"[^>]*aria-current}
    end

    test "has the grab strip, the header slot and the collapse row" do
      html = sidebar(shell())

      assert html =~ ~s(id="sidebar-rail")
      assert html =~ ~r{<div class="app-shell-heading ?" id="app-heading">}
      assert html =~ ~s(id="sidebar-toggle")
      assert html =~ "Collapse sidebar"
      assert html =~ "⌘B"
      # both dispatch the toggle event
      assert count(html, "shadcn:toggle-sidebar") == 2
    end

    test "the search row opens the named dialog and shows the shortcut" do
      html = shell()

      assert sidebar(html) =~
               ~r{id="search-open" class="btn btn-outline btn-sm tooltip tooltip-right app-shell-search" data-tip="Search \(⌘K\)"}

      assert sidebar(html) =~ ~s(<kbd class="kbd kbd-sm app-shell-label">⌘K</kbd>)
      assert html =~ ~s(id="search-open-phone")

      assert count(
               html,
               "&quot;to&quot;:&quot;#search&quot;,&quot;event&quot;:&quot;shadcn:show-dialog&quot;"
             ) == 2
    end

    test "no search button anywhere when search is nil" do
      html = shell(%{search: nil})

      refute html =~ ~s(id="search-open")
      refute html =~ ~s(id="search-open-phone")
      refute html =~ "Search"
      # the phone row still renders (the page header pins below it)
      assert html =~ ~s(id="phone-header")
      # filled, so iOS doesn't fade the glass under the clock
      assert top_row(html) =~ "app-shell-phone-edge"
    end

    test "the environment badge shows only when given" do
      assert shell(%{environment: "Staging"}) =~
               ~r{<span id="environment-badge" class="badge badge-secondary app-shell-label app-shell-badge">\s*Staging\s*</span>}

      refute shell() =~ "environment-badge"
    end

    test "the footer: footer items, the environment badge, Collapse sidebar, then the account menu" do
      html = shell(%{environment: "Staging"})
      [_, footer] = String.split(html, ~s(class="app-shell-footer"), parts: 2)

      positions =
        for id <- ~w(whats-new-open help environment-badge sidebar-toggle user-menu) do
          {index, _} = :binary.match(footer, ~s(id="#{id}"))
          index
        end

      assert positions == Enum.sort(positions)
    end

    test "the account trigger shows initials, name and email" do
      html = sidebar(shell())

      assert html =~
               ~s(<div id="user-menu" class="dropdown dropdown-right dropdown-end app-shell-account">)

      assert html =~ ~s(aria-label="Account menu")
      assert count(html, ~s(<span class="app-shell-avatar">PL</span>)) == 2
      assert html =~ "Pat Lee"
      assert html =~ "pat@example.com"
      assert html =~ "hero-chevron-up-down"
    end

    test "with an avatar, the account button, the menu and the Menu sheet show the photo" do
      html = shell(%{person: Map.put(@person, :avatar, "/people/me/photo")})

      assert count(sidebar(html), ~s(<img src="/people/me/photo" alt="">)) == 2
      assert count(more(html), ~s(<img src="/people/me/photo" alt="">)) == 1
      assert count(html, ~s(<div class="rounded-full text-xs size-8">)) == 3
      refute html =~ "app-shell-avatar"
      assert html =~ "Pat Lee"
    end

    test "a nil or blank avatar keeps the initials" do
      for avatar <- [nil, ""] do
        html = shell(%{person: Map.put(@person, :avatar, avatar)})

        assert count(html, ~s(<span class="app-shell-avatar">PL</span>)) == 3
        refute html =~ "<img"
      end
    end
  end

  describe "app_shell/1 item counts" do
    defp counted_nav(counts) do
      for group <- @nav do
        %{group | items: Enum.map(group.items, &Map.put(&1, :count, counts[&1.id]))}
      end
    end

    test "without counts the items render as before: no pill, no label of their own" do
      html = shell()
      refute html =~ "app-shell-item-count"
      refute html =~ "app-shell-dot"
      refute html =~ "nav-count-"

      assert html =~
               ~r{id="nav-quotes" class="tooltip tooltip-right app-shell-item" data-tip="Quotes">}

      refute html =~ ~s(aria-label="Quotes)
    end

    test "a count is a pill at the row's end, its label and tooltip say it" do
      html = sidebar(shell(%{nav: counted_nav(%{"quotes" => 7})}))

      assert html =~
               ~r{<span class="app-shell-label">Quotes</span>\s*<span id="nav-count-quotes" class="tab-count app-shell-item-count" aria-hidden="true">\s*7\s*</span>\s*</a>}

      assert html =~ ~s(data-tip="Quotes \(7\)")
      assert html =~ ~s(aria-label="Quotes, 7")
      assert count(html, "app-shell-item-count") == 1
    end

    test "the active item keeps its count" do
      html = sidebar(shell(%{nav: counted_nav(%{"orders" => 3})}))
      assert html =~ ~r{id="nav-orders"[^>]*aria-current="page"[^>]*>.*id="nav-count-orders"}s
    end

    test "nothing at 0, nil or a non-integer; 99+ above 99" do
      html =
        shell(%{
          nav: counted_nav(%{"home" => 0, "orders" => nil, "team" => "3", "quotes" => 120})
        })

      for id <- ~w(home orders team), do: refute(html =~ "nav-count-" <> id)
      refute html =~ ~s(aria-label="Home)
      assert html =~ ~r{id="nav-count-quotes"[^>]*>\s*99\+\s*</span>}
      assert html =~ ~s(aria-label="Quotes, 99+")
    end

    test "phones: a dot on the dock's Menu, the pill in the Menu sheet" do
      html = shell(%{nav: counted_nav(%{"orders" => 3, "billing" => 12})})

      assert dock(html) =~
               ~r{id="bar-menu"[^>]*aria-label="Menu, work waiting"[^>]*>\s*<span class="dock-icon" aria-hidden="true">\s*<span class="hero-squares-2x2 dock-icon-outline size-5"></span>\s*<span class="hero-squares-2x2-solid dock-icon-solid size-5"></span>\s*</span>\s*<span class="app-shell-dot" aria-hidden="true"></span>}

      assert count(dock(html), "app-shell-dot") == 1
      refute dock(shell()) =~ "app-shell-dot"

      assert more(html) =~
               ~r{href="/billing"[^>]*aria-label="Billing, 12"[^>]*>.*<span class="app-shell-grow">Billing</span>\s*<span class="tab-count" aria-hidden="true">\s*12\s*</span>}s
    end
  end

  describe "app_shell/1 notifications" do
    test "without it the shell renders as before: no bell, search keeps its hint" do
      html = shell()

      refute html =~ "notifications-open"
      refute html =~ "app-shell-search-row"
      refute html =~ "app-shell-count"
      assert sidebar(html) =~ ~s(<kbd class="kbd kbd-sm app-shell-label">⌘K</kbd>)
    end

    test "a bell link right of search, which drops its hint but keeps its tooltip" do
      html = shell(%{notifications: %{navigate: "/notifications"}})
      side = sidebar(html)

      assert side =~ ~r{<div class="app-shell-search-row">\s*<button[^>]*id="search-open"}
      assert side =~ ~s[data-tip="Search (⌘K)"]
      refute side =~ ~s(<kbd class="kbd kbd-sm app-shell-label">⌘K</kbd>)

      assert side =~
               ~r{<a href="/notifications" data-phx-link="redirect" data-phx-link-state="push" id="notifications-open" class="btn btn-outline btn-sm btn-square tooltip tooltip-right app-shell-notifications"(?=[^>]* aria-label="Notifications")(?=[^>]* data-tip="Notifications")[^>]*>}

      assert side =~ ~s(<span class="hero-bell size-4 shrink-0" aria-hidden="true">)
      refute html =~ "notifications-badge"
      refute html =~ "hero-bell-alert"

      # phones: in the top row, after search
      assert top_row(html) =~ ~r{id="search-open-phone".*id="notifications-open-phone"}s
    end

    test "unread shows a count on the corner, the alert bell, and says it" do
      html = shell(%{notifications: %{navigate: "/notifications", unread: 3}})

      assert html =~
               ~r{id="notifications-badge" class="app-shell-count" aria-hidden="true">\s*3\s*</span>}

      assert html =~
               ~r{id="notifications-badge-phone" class="app-shell-count" aria-hidden="true">\s*3\s*</span>}

      assert count(html, ~s(aria-label="Notifications, 3 unread")) == 2
      assert html =~ ~s[data-tip="Notifications (3 unread)"]

      # the sidebar's and the phone's
      assert count(html, "hero-bell-alert") == 2
    end

    test "99+ above 99, nothing at 0, and a button for phx-click" do
      many = shell(%{notifications: %{navigate: "/n", unread: 150}})
      assert many =~ ~r{id="notifications-badge"[^>]*>\s*99\+\s*</span>}
      assert many =~ ~s(aria-label="Notifications, 150 unread")

      none = shell(%{notifications: %{navigate: "/n", unread: 0}})
      refute none =~ "notifications-badge"
      assert none =~ ~s(aria-label="Notifications")

      click =
        shell(%{
          notifications: %{"phx-click": JS.dispatch("x", to: "#inbox"), unread: 1, label: "Inbox"}
        })

      assert click =~
               ~r{<button type="button" id="notifications-open"[^>]*aria-label="Inbox, 1 unread"}
    end

    test "with no search, the bell is the row" do
      html = shell(%{search: nil, notifications: %{navigate: "/n"}})

      refute html =~ ~s(id="search-open")

      assert sidebar(html) =~
               ~r{<div class="app-shell-search-row">\s*<a[^>]*id="notifications-open"}

      assert html =~ ~s(id="notifications-open-phone")
    end
  end

  describe "app_shell/1 chat" do
    test "disabled, keeps its place with no link, click or dot, and says why" do
      html =
        shell(%{
          calendar: %{navigate: "/a"},
          notifications: %{navigate: "/n"},
          chat: %{
            disabled: true,
            tip: "Coming soon",
            navigate: "/chat",
            unread: true
          }
        })

      assert sidebar(html) =~ ~r{id="calendar-open".*id="chat-open".*id="notifications-open"}s
      assert count(html, ~s(aria-disabled="true")) == 2
      assert count(html, ~s(aria-label="Chat, Coming soon")) == 2
      assert count(html, ~s(data-tip="Coming soon")) == 2
      assert html =~ ~r{<button[^>]*id="chat-open"[^>]*>}
      assert html =~ ~r{<button[^>]*id="chat-open-phone"[^>]*>}
      refute html =~ ~s(/chat")
      refute html =~ ~s(id="chat-dot)

      # in the phone's dock too, under its own name, the tip opening above it
      [_, dock] =
        Regex.run(
          ~r{<nav id="bottom-bar".*?(<button[^>]*id="chat-open-phone".*?</button>)}s,
          html
        )

      assert dock =~ "tooltip tooltip-top"
      assert dock =~ ~r{class="dock-label">\s*Chat\s*<}
    end

    test "sits between calendar and the bell, with a dot only while unread" do
      extra = %{calendar: %{navigate: "/a"}, notifications: %{navigate: "/n"}}
      html = shell(Map.put(extra, :chat, %{navigate: "/chat", unread: true}))

      assert sidebar(html) =~ ~r{id="calendar-open".*id="chat-open".*id="notifications-open"}s
      assert html =~ ~s(id="chat-dot")
      assert html =~ ~s(id="chat-dot-phone")
      assert count(html, ~s(aria-label="Chat, unread")) == 2

      assert dock(html) =~ ~r{id="calendar-open-phone".*id="chat-open-phone"}s

      quiet = shell(Map.put(extra, :chat, %{navigate: "/chat", unread: false, active: true}))
      refute quiet =~ "chat-dot"
      assert count(quiet, ~s(aria-label="Chat")) == 2
      assert count(quiet, "hero-chat-bubble-left-right-solid") == 2
      refute shell(extra) =~ "chat-open"
    end

    test "on its own it makes the row icon buttons" do
      side = sidebar(shell(%{chat: %{navigate: "/chat"}}))
      assert side =~ ~r{app-shell-search-row" data-icons>.*id="search-open".*id="chat-open"}s
    end
  end

  describe "app_shell/1 calendar" do
    test "without it search keeps its label beside the bell" do
      side = sidebar(shell(%{notifications: %{navigate: "/n"}}))

      refute side =~ "calendar-open"
      refute side =~ "data-icons"
      assert side =~ ~s(<span class="app-shell-label app-shell-grow">Search</span>)
    end

    test "search, calendar and the bell: three icon buttons, in that order" do
      html = shell(%{calendar: %{navigate: "/appointments"}, notifications: %{navigate: "/n"}})
      side = sidebar(html)

      assert side =~
               ~r{<div class="app-shell-search-row" data-icons>\s*<button[^>]*id="search-open".*id="calendar-open".*id="notifications-open"}s

      # search is the magnifying glass alone, still named with its shortcut
      refute side =~ ~s(<span class="app-shell-label app-shell-grow">Search</span>)
      assert side =~ ~s(aria-label="Search")
      assert side =~ ~s[data-tip="Search (⌘K)"]

      assert side =~
               ~r{<a href="/appointments" data-phx-link="redirect" data-phx-link-state="push" id="calendar-open" class="btn btn-outline btn-sm tooltip tooltip-right app-shell-calendar"(?=[^>]* aria-label="Calendar")(?=[^>]* data-tip="Calendar")[^>]*>}

      assert side =~ ~s(<span class="hero-calendar size-4 shrink-0" aria-hidden="true">)

      # phones: a page, so in the dock
      assert dock(html) =~ ~s(id="calendar-open-phone")
      refute top_row(html) =~ "calendar-open-phone"
    end

    test "a label, active, and a button for phx-click" do
      html =
        shell(%{
          calendar: %{
            "phx-click": JS.dispatch("x", to: "#cal"),
            label: "Appointments",
            active: true
          }
        })

      assert html =~ ~r{<button type="button" id="calendar-open"[^>]*aria-label="Appointments"}
      assert count(html, ~s(aria-label="Appointments")) == 2
      assert count(html, ~s(aria-current="page")) >= 2
      # the current page: the solid icon, on desktop and phones
      assert count(html, ~s(<span class="hero-calendar-solid size-)) == 1
      refute html =~ ~s(<span class="hero-calendar size-)
      # the dock has both, and the theme shows the filled one on the current page
      assert dock(html) =~ ~s(<span class="hero-calendar dock-icon-outline size-5")
      assert dock(html) =~ ~s(<span class="hero-calendar-solid dock-icon-solid size-5")
      # without notifications the row is search and calendar, icons both
      assert sidebar(html) =~ ~s(<div class="app-shell-search-row" data-icons>)
      refute html =~ "notifications-open"
    end

    test "with no search, calendar and the bell are the row" do
      html = shell(%{search: nil, calendar: %{navigate: "/a"}, notifications: %{navigate: "/n"}})

      refute html =~ ~s(id="search-open")

      assert sidebar(html) =~
               ~r{<div class="app-shell-search-row" data-icons>\s*<a[^>]*id="calendar-open"}

      assert html =~ ~s(id="calendar-open-phone")
    end
  end

  describe "app_shell/1 my requests and get help" do
    test "without them the shell renders as before" do
      html = shell()

      refute html =~ "app-shell-requests-row"
      refute html =~ "requests-open"
      refute html =~ "help-open"
      refute html =~ "app-shell-count"
    end

    test "the row sits right above Collapse sidebar, with Get help right of it" do
      html =
        shell(%{
          environment: "Staging",
          requests: %{navigate: "/requests"},
          help: %{"phx-click": JS.dispatch("shadcn:show-dialog", to: "#help-dialog")}
        })

      side = sidebar(html)

      assert side =~
               ~r{id="environment-badge".*<div class="app-shell-requests-row">\s*<a[^>]*id="requests-open".*id="help-open".*</div>\s*<button[^>]*id="sidebar-toggle"}s

      assert side =~
               ~r{<a href="/requests" data-phx-link="redirect" data-phx-link-state="push" id="requests-open" class="tooltip tooltip-right app-shell-item app-shell-requests"(?=[^>]* aria-label="My requests")(?=[^>]* data-tip="My requests")[^>]*>}

      assert side =~ ~s(<span class="hero-inbox size-4 shrink-0" aria-hidden="true">)
      assert side =~ ~s(<span class="app-shell-label app-shell-grow">My requests</span>)

      refute side =~ ~r{id="requests-open"[^>]*aria-current}

      refute html =~ "requests-badge"

      assert side =~
               ~r{<button type="button" id="help-open" class="btn btn-outline btn-sm btn-square tooltip tooltip-right app-shell-help"(?=[^>]* aria-label="Get help")(?=[^>]* data-tip="Get help")}

      assert side =~
               ~s(<span class="hero-question-mark-circle size-4 shrink-0" aria-hidden="true">)

      assert html =~ "#help-dialog"
    end

    test "phones: Get help ends the top row, My requests a Menu row" do
      html =
        shell(%{
          notifications: %{navigate: "/n"},
          requests: %{navigate: "/requests", unread: 2},
          help: %{"phx-click": JS.dispatch("x")}
        })

      phone = section(html, "phone-header", "page-content")

      assert phone =~
               ~r{id="notifications-open-phone".*<button type="button" id="help-open-phone"[^>]*aria-label="Get help"}s

      sheet = more(html)

      assert sheet =~
               ~r{id="help-phone".*<a href="/requests"[^>]*id="requests-open-phone" class="app-shell-sheet-row" aria-label="My requests, 2 unread">.*id="account-phone"}s

      assert sheet =~
               ~r{id="requests-badge-phone" class="app-shell-count" aria-hidden="true">\s*2\s*</span>}

      refute sheet =~ "help-open"
    end

    test "unread shows the count and says it, 99+ above 99, nothing at 0" do
      html = shell(%{requests: %{navigate: "/r", unread: 2}})

      assert html =~
               ~r{id="requests-badge" class="app-shell-count" aria-hidden="true">\s*2\s*</span>}

      assert count(html, ~s(aria-label="My requests, 2 unread")) == 2
      assert html =~ ~s[data-tip="My requests (2 unread)"]

      many = shell(%{requests: %{navigate: "/r", unread: 120}})
      assert many =~ ~r{id="requests-badge"[^>]*>\s*99\+\s*</span>}

      none = shell(%{requests: %{navigate: "/r", unread: 0}})
      refute none =~ "requests-badge"
      assert none =~ ~s(aria-label="My requests")
    end

    test "label, icon, active and a phx-click row; each one on its own" do
      html =
        shell(%{
          requests: %{
            "phx-click": JS.dispatch("x"),
            label: "Feedback",
            icon: "hero-chat-bubble-left-right",
            active: true
          }
        })

      assert html =~
               ~r{<button type="button" id="requests-open" class="tooltip tooltip-right app-shell-item app-shell-requests"[^>]*aria-label="Feedback"}

      assert html =~ ~r{id="requests-open"[^>]*aria-current="page"}
      assert html =~ ~r{id="requests-open-phone"[^>]*aria-current="page"}

      assert html =~ "hero-chat-bubble-left-right size-4"
      refute html =~ "help-open"

      help_only = shell(%{help: %{navigate: "/help-center", label: "Help"}})

      assert sidebar(help_only) =~
               ~r{<div class="app-shell-requests-row">\s*<a href="/help-center"[^>]*id="help-open"[^>]*aria-label="Help"}

      refute help_only =~ "requests-open"
      assert help_only =~ ~s(id="help-open-phone")
    end
  end

  describe "app_shell/1 footer items below My requests" do
    defp below_shell(extra) do
      assigns =
        Map.merge(
          %{nav: @nav, person: @person, requests: nil, help: nil, collapse_row: true},
          extra
        )

      render(~H"""
      <.app_shell
        nav={@nav}
        person={@person}
        environment="Staging"
        requests={@requests}
        help={@help}
        collapse_row={@collapse_row}
      >
        <:footer_item id="docs" icon="hero-book-open" label="Docs" href="/docs" />
        <:footer_item
          id="whats-new-open"
          icon="hero-megaphone"
          label="What's new"
          position="below_requests"
          phx-click={JS.dispatch("shadcn:show-dialog", to: "#whats-new")}
        />
        <:footer_item id="status" icon="hero-signal" label="Status" href="/status" position="top" />
        <:account_item id="account" icon="hero-user-circle" navigate="/account">Account</:account_item>
        <:account_item :if={!@collapse_row} id="sidebar" sidebar_toggle />
        <:account_item id="out" href="/out" destructive divider>Sign out</:account_item>
        <p>Page</p>
      </.app_shell>
      """)
    end

    test "a below_requests item goes right under the requests row; the others stay on top" do
      html =
        below_shell(%{requests: %{navigate: "/requests"}, help: %{"phx-click": JS.dispatch("x")}})

      side = sidebar(html)

      assert side =~
               ~r{<div class="app-shell-footer">\s*<a href="/docs" id="docs"[^>]*>.*id="status".*id="environment-badge".*<div class="app-shell-requests-row">.*id="help-open".*</div>\s*<button type="button" id="whats-new-open" class="tooltip tooltip-right app-shell-item"[^>]*data-tip="What&#39;s new"[^>]*>.*</button>\s*<button[^>]*id="sidebar-toggle"}s

      assert count(side, ~s(id="whats-new-open")) == 1

      # the Menu sheet follows: top items, My requests, then the item under it
      assert more(html) =~
               ~r{id="docs-phone".*id="status-phone".*id="requests-open-phone".*id="whats-new-open-phone" class="app-shell-sheet-row".*id="account-phone"}s
    end

    test "without requests it takes the row's place, above Collapse sidebar" do
      html = below_shell(%{})

      assert sidebar(html) =~
               ~r{id="status".*id="environment-badge".*id="whats-new-open".*id="sidebar-toggle"}s

      refute html =~ "app-shell-requests-row"
      assert more(html) =~ ~r{id="status-phone".*id="whats-new-open-phone".*id="account-phone"}s
    end

    test "with the sidebar toggle in the account menu it sits right above the account menu" do
      html =
        below_shell(%{
          requests: %{navigate: "/requests"},
          help: %{"phx-click": JS.dispatch("x")},
          collapse_row: false
        })

      assert sidebar(html) =~
               ~r{id="help-open".*</div>\s*<button type="button" id="whats-new-open".*</button>\s*<button[^>]*id="sidebar-toggle"[^>]*data-rail-only.*id="user-menu"}s

      assert section(html, "user-menu", "main") =~ ~s(id="user-menu-sidebar")
      refute more(html) =~ "account-phone-sidebar"
    end
  end

  describe "app_shell/1 footer and account items" do
    test "footer items render in the sidebar and in the Menu sheet" do
      html = shell()

      assert sidebar(html) =~
               ~r{<button type="button" id="whats-new-open" class="tooltip tooltip-right app-shell-item"[^>]*data-tip="What&#39;s new"}

      assert sidebar(html) =~
               ~r{<a href="/help" id="help" class="tooltip tooltip-right app-shell-item"}

      assert more(html) =~
               ~r{<button type="button" id="whats-new-open-phone" class="app-shell-sheet-row"}

      assert more(html) =~ ~r{<a href="/help" id="help-phone" class="app-shell-sheet-row"}
      assert count(html, "#whats-new") == 2
    end

    test "account items render in the menu and the Menu sheet, theme row after the first section" do
      html = shell()
      menu = section(html, "user-menu", "main")
      sheet = more(html)

      for {part, prefix} <- [{menu, "user-menu-"}, {sheet, "account-phone-"}] do
        assert part =~ ~r{<a href="/account"[^>]*id="#{prefix}account" class="app-shell-menu-row"}
        assert part =~ ~r{id="#{prefix}notifications"}

        # Account, Notifications, Theme, a line, Support, Feedback, a line, Sign out
        order =
          Regex.scan(
            ~r{id="#{prefix}(account|notifications|support|feedback|sign-out)"|(app-shell-theme-row)|(class="app-shell-sep")},
            part
          )
          |> Enum.map(fn match -> match |> Enum.drop(1) |> Enum.find(&(&1 != "")) end)

        assert order == [
                 "class=\"app-shell-sep\"",
                 "account",
                 "notifications",
                 "app-shell-theme-row",
                 "class=\"app-shell-sep\"",
                 "support",
                 "feedback",
                 "class=\"app-shell-sep\"",
                 "sign-out"
               ]
      end

      assert sheet =~ ~s(id="account-phone" class="app-shell-more-account")
      # the theme toggle in both
      assert count(html, ~s(class="theme-toggle ")) == 2
    end

    test "soon items are muted, marked Soon and do nothing" do
      html = shell()

      assert html =~
               ~r{<div id="user-menu-support" class="app-shell-menu-row" data-soon>\s*<span class="hero-lifebuoy size-4 shrink-0" aria-hidden="true"></span>\s*<span class="app-shell-grow">Support</span>\s*<span class="badge badge-outline">Soon</span>}

      assert html =~ ~r{<div id="account-phone-feedback" class="app-shell-menu-row" data-soon>}
      assert count(html, ">Soon</span>") == 4
    end

    test "destructive items link with their method and get the destructive variant" do
      html = shell()

      for id <- ~w(user-menu-sign-out account-phone-sign-out) do
        assert html =~
                 ~r{<a href="/sign-out" data-method="delete" data-csrf="[^"]+" data-to="/sign-out" id="#{id}" class="app-shell-menu-row" data-variant="destructive">}
      end

      refute html =~ ~r{id="user-menu-account"[^>]*data-variant}
    end

    test "a leading divider adds no second line under the person" do
      assigns = %{nav: @nav, person: @person}

      html =
        render(~H"""
        <.app_shell nav={@nav} person={@person}>
          <:account_item id="out" href="/out" divider destructive>Sign out</:account_item>
          content
        </.app_shell>
        """)

      menu = section(html, "user-menu", "main")
      assert count(menu, ~s(class="app-shell-sep")) == 1
      assert menu =~ ~r{id="user-menu-out".*app-shell-theme-row}s
    end
  end

  describe "app_shell/1 phones" do
    @actions %{
      home: %{navigate: "/"},
      calendar: %{navigate: "/calendar"},
      chat: %{navigate: "/chat", unread: true},
      notifications: %{navigate: "/n", unread: 3},
      help: %{"phx-click": JS.dispatch("x")}
    }

    defp dock_ids(html),
      do:
        ~r{<(?:a|button)[^>]* id="([\w-]+)"}
        |> Regex.scan(dock(html), capture: :all_but_first)
        |> List.flatten()

    defp labels(html),
      do:
        ~r{<span class="dock-label">([^<]+)</span>}
        |> Regex.scan(dock(html), capture: :all_but_first)
        |> List.flatten()

    test "the dock holds Home, Calendar and Chat, then the page shown; Menu is apart" do
      html = shell(@actions)
      assert labels(html) == ["Home", "Calendar", "Chat", "Orders", "Menu"]

      # Menu comes after the dock closes, and opens the sheet
      assert dock(html) =~ ~r{id="page-open-phone".*</a>\s*</div>\s*<button[^>]*id="bar-menu"}s
      assert dock(html) =~ ~r{<button type="button" id="bar-menu" [^>]*aria-haspopup="dialog"}
      assert dock(html) =~ "&quot;to&quot;:&quot;#more-nav&quot;"

      # search and the bell aren't pages
      refute dock(html) =~ "search-open"
      refute dock(html) =~ "notifications-open"
    end

    test "the page shown takes its short name and filled icon, and keeps its full name" do
      nav = [
        %{
          label: nil,
          items: [
            %{
              id: "results",
              label: "Appointment results",
              short: "Results",
              path: "/results",
              icon: "hero-check-badge",
              solid_icon: "hero-check-badge-solid"
            }
          ]
        }
      ]

      html = shell(Map.merge(@actions, %{nav: nav, active: "results"}))
      assert List.delete(labels(html), "Menu") == ["Home", "Calendar", "Chat", "Results"]
      assert dock(html) =~ ~r{href="/results"[^>]*id="page-open-phone"}
      assert dock(html) =~ ~s(aria-label="Appointment results")
      assert dock(html) =~ "hero-check-badge-solid"
    end

    test "one page is lit: its own button, or the one that slid in" do
      lit = fn html ->
        ~r{id="([\w-]+)"[^>]*class="[^"]*dock-active}
        |> Regex.scan(dock(html), capture: :all_but_first)
        |> List.flatten()
      end

      assert lit.(shell(@actions)) == ["page-open-phone"]

      for {key, id} <- [home: "home-open-phone", calendar: "calendar-open-phone"] do
        html =
          shell(
            %{@actions | key => Map.put(@actions[key], :active, true)}
            |> Map.put(:active, "x")
          )

        assert lit.(html) == [id]
        refute html =~ "page-open-phone"
      end

      on_requests = shell(%{active: "x", requests: %{navigate: "/r", active: true}})
      assert lit.(on_requests) == ["page-open-phone"]
      assert labels(on_requests) == ["My requests", "Menu"]
      refute shell(%{active: nil}) =~ "page-open-phone"
    end

    test "with no page to hold there's no dock, just Menu" do
      assert dock_ids(shell(%{active: nil})) == ["bar-menu"]
      refute shell(%{active: nil}) =~ "app-shell-dock "
    end

    test "more can be given" do
      more = [%{label: "Phone", items: Enum.flat_map(@nav, & &1.items) |> Enum.drop(1)}]
      html = shell(%{more: more})

      sheet = more(html)
      assert sheet =~ ~s(<div class="app-shell-more-label">Phone</div>)
      refute sheet =~ ~s(href="/")
      assert sheet =~ ~s(href="/billing")
      # the sidebar still shows nav
      assert sidebar(html) =~ ~s(id="nav-home")
    end

    test "the Menu sheet lists the groups, the footer items and the account" do
      html = more(shell())

      assert html =~ ~s(class="drawer-bottom app-shell-more" aria-label="Menu")
      assert html =~ ~s(<div class="app-shell-more-label">Sales</div>)
      assert count(html, ~s(class="app-shell-sheet-row")) == 6 + 2
      assert html =~ ~r{href="/orders"[^>]*class="app-shell-sheet-row" aria-current="page"}
      assert html =~ "Pat Lee"
    end

    test "the top row holds the slot, then Search, Notifications and Get help in one group" do
      html = top_row(shell(@actions))

      assert html =~
               ~r{<span id="phone-title">Acme</span>.*app-shell-phone-actions.*id="search-open-phone".*id="notifications-open-phone".*id="help-open-phone"}s

      assert html =~ "&quot;to&quot;:&quot;#search&quot;"
      refute html =~ "calendar-open-phone"
      refute top_row(shell(%{search: nil})) =~ "app-shell-phone-actions"
    end

    test "app_shell_phone_title/1: two lines, a chevron when it opens something" do
      assigns = %{}

      html =
        render(~H"""
        <.app_shell_phone_title id="t" icon="hero-cube" title="Acme" subtitle="North" chevron />
        """)

      assert html =~ ~r{<span class="app-shell-phone-title" id="t">}
      assert html =~ ~r{<span>Acme</span>\s*<span>North</span>}
      assert html =~ "hero-chevron-down"

      refute render(~H"""
             <.app_shell_phone_title icon="hero-cube" title="Acme" />
             """) =~ "hero-chevron-down"
    end
  end

  describe "app_shell/1 main" do
    test "#main holds the page; narrow by default, wide and fill on request" do
      html = shell()

      assert html =~ ~s(<main id="main" class="app-shell-main">)
      assert html =~ ~r{<div class="app-shell-page">\s*<p id="page-content">}

      assert shell(%{wide: true, fill: true}) =~
               ~s(<div class="app-shell-page" data-wide data-fill>)
    end

    test "renders no inline event handler" do
      refute shell() =~ ~r/\son[a-z]+=/
    end
  end

  describe "app_shell_heading/1" do
    test "a tile, title and subtitle; tip and chevron on request" do
      assigns = %{}

      plain =
        render(~H"""
        <.app_shell_heading icon="hero-cube" title="Acme" />
        """)

      trigger =
        render(~H"""
        <.app_shell_heading
          tabindex="0"
          role="button"
          icon="hero-cube"
          title="Acme"
          subtitle="Grandville"
          tip="Acme · Grandville"
          chevron
        />
        """)

      assert plain =~ ~r{<div class="app-shell-heading ?">}
      assert plain =~ ~s(<span class="app-shell-tile"><span class="hero-cube size-4")
      assert plain =~ ~s(<span class="app-shell-heading-title">Acme</span>)
      refute plain =~ "subtitle"
      refute plain =~ "chevron"

      assert trigger =~
               ~s(<div class="app-shell-heading tooltip tooltip-right" data-tip="Acme · Grandville" role="button" tabindex="0">)

      assert trigger =~ ~s(<span class="app-shell-heading-subtitle">Grandville</span>)
      assert trigger =~ "hero-chevron-up-down"
    end
  end

  describe "app_shell/1 collapse_row and sidebar_toggle" do
    defp menu_shell(collapse_row) do
      assigns = %{nav: @nav, person: @person, collapse_row: collapse_row}

      render(~H"""
      <.app_shell nav={@nav} person={@person} collapse_row={@collapse_row}>
        <:account_item id="account" icon="hero-user-circle" navigate="/account">Account</:account_item>
        <:account_item id="sidebar" sidebar_toggle divider />
        <:account_item id="help" icon="hero-lifebuoy" href="/help">Help</:account_item>
        <:account_item id="out" href="/out" destructive divider>Sign out</:account_item>
        <p>Page</p>
      </.app_shell>
      """)
    end

    test "by default the collapse row is a normal row" do
      html = sidebar(shell())
      assert html =~ ~s(id="sidebar-toggle")
      refute html =~ "data-rail-only"
    end

    test "collapse_row={false} keeps the row only as the rail's Expand button" do
      html = sidebar(menu_shell(false))

      assert html =~
               ~r{<button type="button" id="sidebar-toggle" data-tip="Expand sidebar \(⌘B\)" data-rail-only}

      # the grab strip still toggles too
      assert html =~ ~s(id="sidebar-rail")
      assert html =~ ~s(data-rail-only)
    end

    test "a sidebar_toggle account item is the toggle in the menu, worded by state" do
      html = menu_shell(false)
      menu = section(html, "user-menu", "main")

      assert menu =~
               ~r{<button type="button" id="user-menu-sidebar" class="app-shell-menu-row" data-sidebar-toggle phx-click="[^"]*shadcn:toggle-sidebar}

      assert menu =~ ~s(<span class="app-shell-grow app-shell-if-open">Collapse sidebar</span>)
      assert menu =~ ~s(<span class="app-shell-grow app-shell-if-collapsed">Expand sidebar</span>)
      assert menu =~ ~s(<kbd class="kbd kbd-sm">⌘B</kbd>)

      # person | account + theme | toggle, help | sign out
      assert count(menu, ~s(class="app-shell-sep")) == 3
    end

    test "the Menu sheet leaves the sidebar toggle out and keeps its divider" do
      sheet = more(menu_shell(false))

      refute sheet =~ "account-phone-sidebar"
      refute sheet =~ "Collapse sidebar"
      assert sheet =~ ~s(id="account-phone-help")

      # person line, then account + theme | help | sign out
      assert count(sheet, ~s(class="app-shell-sep")) == 3

      [_, after_theme] = String.split(sheet, "app-shell-theme-row", parts: 2)
      [between, _] = String.split(after_theme, ~s(id="account-phone-help"), parts: 2)
      assert between =~ ~s(class="app-shell-sep")
    end
  end

  describe "toggle_sidebar/1" do
    test "dispatches shadcn:toggle-sidebar" do
      assert toggle_sidebar() == JS.dispatch("shadcn:toggle-sidebar")
    end
  end

  describe "theme_toggle/1" do
    test "system, light and dark buttons dispatch phx:set-theme" do
      assigns = %{}

      html =
        render(~H"""
        <ShadcnDaisyui.Components.theme_toggle />
        """)

      branded =
        render(~H"""
        <ShadcnDaisyui.Components.theme_toggle light="acme" dark="acme-dark" />
        """)

      assert html =~ ~s(role="group" aria-label="Theme")
      assert html =~ ~s(<span class="theme-toggle-thumb" aria-hidden="true"></span>)

      for theme <- ~w(system shadcn shadcn-dark) do
        assert html =~ ~s(data-phx-theme="#{theme}")
      end

      assert count(html, "phx:set-theme") == 3
      assert branded =~ ~s(data-phx-theme="acme")
      assert branded =~ ~s(data-phx-theme="acme-dark")
    end
  end
end
