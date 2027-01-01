defmodule ShadcnDaisyuiDemoWeb.AppShellPageTest do
  use ShadcnDaisyuiDemoWeb.ConnCase

  alias ShadcnDaisyuiDemoWeb.ShellPreview

  describe "/docs/app-shell" do
    test "shows the shell on desktop and on a phone, the page header and the command dialog",
         %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell") |> html_response(200)

      assert html =~ "App shell"
      assert html =~ ~s(id="shell-desktop")
      assert html =~ ~s(src="/docs/app-shell/preview/home")
      assert html =~ ~s(id="shell-phone")
      assert html =~ ~s(src="/docs/app-shell/preview/order")
      assert html =~ ~s(src="/docs/app-shell/preview/account-menu")
      assert html =~ ~s(src="/docs/app-shell/preview/rail")
      assert html =~ "&lt;.page_header"
      # a live palette without a shortcut (⌘K on this site is the docs search)
      assert html =~ ~s(id="shell-switcher")
      assert html =~ ~s(data-shortcut="")
      # listed with the other guides in the sidebar
      assert html =~ ~s(href="/docs/app-shell")
    end
  end

  describe "/docs/app-shell/preview/:page" do
    test "every preview page renders the shell with its item active", %{conn: conn} do
      for page <- ShellPreview.pages() do
        html = conn |> get(~p"/docs/app-shell/preview/#{page}") |> html_response(200)
        active = ShellPreview.page(page).active

        assert html =~ ~s(id="shell" class="app-shell)
        assert html =~ ~r{id="nav-#{active}"[^>]*aria-current="page"}
        assert html =~ ~s(id="page-header")
        # its own ⌘K search, not the docs one
        assert html =~ ~s(<dialog id="search")
        # the bell beside search, with its unread count
        assert html =~ ~s(id="notifications-open")
        assert html =~ ~s(aria-label="Notifications, 3 unread")
        # My requests above Collapse sidebar, Get help beside it and on phones
        assert html =~ ~s(id="requests-open")
        assert html =~ ~s(aria-label="My requests, 2 unread")
        assert html =~ ~s(id="help-open")
        assert html =~ ~s(id="help-open-phone")
        assert html =~ ~s(id="requests-open-phone")
        refute html =~ "docs-search-palette"
      end
    end

    test "the record page has crumbs back to its list", %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell/preview/order") |> html_response(200)

      assert html =~ ~r{<a href="/docs/app-shell/preview/orders"[^>]*id="page-header-back"}
      assert html =~ ~s(<span aria-current="page">#1042</span>)
    end

    test "the record page's dialogs sit straight in its reading-width page, no wrapper",
         %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell/preview/order") |> html_response(200)
      doc = LazyHTML.from_document(html)

      dialogs = LazyHTML.query(doc, ".app-shell-page:not([data-wide]) > dialog")
      assert LazyHTML.attribute(dialogs, "id") == ["discard", "activity-log"]
      assert LazyHTML.query(doc, "#discard.alert-dialog") |> Enum.count() == 1
      assert LazyHTML.query(doc, "#activity-log.sheet") |> Enum.count() == 1
      # Cancel asks first; the Activity card's "View all" opens the sheet
      assert html =~ ~r{id="order-cancel"[^>]*phx-click="[^"]*discard}
      assert html =~ ~r{id="activity-all"[^>]*phx-click="[^"]*activity-log}
    end

    test "What's new sits under My requests, in the sidebar and the Menu sheet", %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell/preview/home") |> html_response(200)

      assert html =~
               ~r{id="environment-badge".*id="requests-open".*id="help-open".*id="whats-new-open".*id="sidebar-toggle"}s

      assert html =~ ~r{id="requests-open-phone".*id="whats-new-open-phone".*id="account-phone"}s
    end

    test "Orders and Quotes show how many wait: pills in the sidebar, a dot on the dock's Menu",
         %{
           conn: conn
         } do
      html = conn |> get(~p"/docs/app-shell/preview/orders") |> html_response(200)
      assert html =~ ~r{id="nav-count-orders"[^>]*>\s*3\s*</span>}
      assert html =~ ~r{id="nav-count-quotes"[^>]*>\s*7\s*</span>}
      refute html =~ "nav-count-customers"
      assert html =~ ~r{id="bar-menu"[^>]*aria-label="Menu, work waiting"}

      guide = conn |> get(~p"/docs/app-shell") |> html_response(200)
      assert guide =~ "Counts on items"
    end

    test "the table page is wide and fills the window", %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell/preview/orders") |> html_response(200)
      assert html =~ ~s(class="app-shell-page" data-wide data-fill)
    end

    test "the account-menu page moves the sidebar toggle into the menu", %{conn: conn} do
      html = conn |> get(~p"/docs/app-shell/preview/account-menu") |> html_response(200)
      assert html =~ ~r{id="sidebar-toggle"[^>]*data-rail-only}
      assert html =~ ~s(id="user-menu-sidebar")
      # What's new stays under My requests, as on the other pages
      assert html =~ ~r{id="requests-open".*id="whats-new-open".*id="sidebar-toggle"}s
      refute html =~ ~s(id="user-menu-whats-new")

      home = conn |> get(~p"/docs/app-shell/preview/home") |> html_response(200)
      refute home =~ "data-rail-only"
      refute home =~ ~s(id="user-menu-sidebar")
    end

    test "the rail page starts collapsed; the others leave it to the browser", %{conn: conn} do
      rail = conn |> get(~p"/docs/app-shell/preview/rail") |> html_response(200)
      assert rail =~ ~r{<html[^>]*data-sidebar="collapsed"}

      home = conn |> get(~p"/docs/app-shell/preview/home") |> html_response(200)
      refute home =~ ~r{<html[^>]*data-sidebar=}
    end

    test "an unknown page is a 404", %{conn: conn} do
      assert conn |> get(~p"/docs/app-shell/preview/nope") |> html_response(404)
    end
  end
end
