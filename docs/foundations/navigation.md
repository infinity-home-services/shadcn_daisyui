# shadcn_daisyui - navigation

Where navigation lives at each window size class, and how deep structures travel.

## Rules

- Navigation pattern follows the window size class (`foundations-layout.md`):
  - **compact** → bottom navigation. [web] `dock` recipe. [ios] `TabView`.
  - **medium** → top navbar ([web] `navbar`) or the bottom nav carried over -
    pick one per app and keep it.
  - **expanded** → sidebar. [web] `<.app_shell>` (16rem sidebar collapsing to a
    3rem icon rail; it shows from 48rem and the dock below that), or
    `<.sidebar_layout>` for a plain layout. [ios] `NavigationSplitView`.
- Bottom navigation holds **3-5 items**, each with icon + label, always
  visible; never scroll a tab bar. Two shapes: an app of up to five sections
  puts the sections there; an app of many pages (`<.app_shell>`) keeps its
  two or three everyday pages there (home, calendar, chat), shows the current
  page beside them when it's another one, and has a labelled **Menu** apart
  from them that opens every page in a bottom sheet. Only pages go in it:
  search, notifications and help sit together in the top row.
- Never hide navigation behind an unlabelled hamburger at the top on compact:
  Menu sits in the bottom bar, in reach of the thumb.
- One primary navigation surface per screen. Tabs within a page are for peer
  content views, not navigation - and never nest tab bars.
- In-page rows of link tabs (saved views, filters, settings sections) are
  `<.tab_nav>`: tabs that don't fit move, in order, into a trailing More menu,
  and the current tab always stays visible (when even it and More don't fit,
  every tab folds into the menu and the trigger names the current tab, label
  truncated, count kept). Never wrap a tab row to two lines
  or scroll it sideways. [ios] A segmented `Picker` for 2-4 views, else one
  `Menu` labelled with the current view.
- Breadcrumbs appear at medium and expanded only, never on compact.
- Keep destination order, icons, and labels identical across platforms - the web
  bottom dock and the iOS tab bar should read the same.
- Deep navigation: drill-down pushes (detail screens) vs. self-contained tasks
  as modal sheets/dialogs. Pushing = "going somewhere"; sheet = "doing something
  and coming back". See `foundations-interaction.md` for dismissal rules.
- [ios] The system back gesture and back button are sacred - never custom back
  buttons, never block swipe-back.

## Reference

| Class | Primary nav | Secondary nav | Detail |
|---|---|---|---|
| compact | bottom dock / `TabView`, 3-5 items | Menu sheet, or a drawer for settings etc. | push / full-screen |
| medium | navbar (or carried-over bottom nav) | dropdown menus in navbar | push / dialog |
| expanded | sidebar 16rem (3rem rail), grouped sections | sidebar groups + collapsible | content pane / dialog |

Web recipes: a signed-in app's sidebar, dock and Menu sheet are `<.app_shell>`;
otherwise bottom dock `<div class="dock">…`, navbar `<div class="navbar">…`,
a plain sidebar via `<.sidebar_layout>` with `<.sidebar_group>` sections,
breadcrumbs `<.breadcrumb>` (last item = current page, no link).

## iOS / SwiftUI notes

- `TabView` on compact and `NavigationSplitView` on regular width; let size class
  drive the switch, don't hardcode device checks.
- Sheets: use `.sheet` with detents for sub-tasks; `.fullScreenCover` only for
  flows that must own the screen (onboarding, capture).
- Tab bar items use SF Symbols matching the web icon's meaning (not necessarily
  its exact glyph) - keep labels identical.
