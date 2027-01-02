# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html)
(0.x: minor versions may contain breaking changes, noted explicitly).

## [Unreleased]

## [0.69.0] - 2027-01-02

Everywhere fills a phone's screen, with an arrow back to the list.

### Changed

- On phones, a `<.command everywhere>` opened from a list fills the screen, as it
  does elsewhere, with an arrow back to the list (the words kept) in place of the
  page's top row and the switch. The list's own search keeps its switch.

### Fixed

- Opened with the phone's keyboard away (back from a result, or a list with no
  match), it no longer draws a focus ring on a button.

## [0.68.2] - 2027-01-02

The search box's focus ring is whole on phones.

### Fixed

- On phones, the box of a `<.command everywhere>` opened from a list keeps the
  top of its focus ring. The dialog's edge cut it off.

## [0.68.1] - 2027-01-02

A search keeps its words while the phone's keyboard is away.

### Fixed

- `<.command on_search>` keeps what was typed when its results arrive while the
  box isn't in use: the keyboard put away, back from a result, or "Search all
  of Atlas" on a list with no match. A LiveView patch emptied it.

## [0.68.0] - 2027-01-02

Phones can have one search icon: a list's own search, with a switch to
everywhere.

### Added

- `<.command everywhere="All of Atlas">`: on phones the shell's search icon is
  the only one. On a page with a `<.table_toolbar>` it opens the list's search,
  with a switch under the box, the list or everywhere, that carries the words
  both ways. On any other page it opens the command. Without it nothing changes,
  and computers keep both searches.
- Going back from a result, on a phone, opens that command's results again.
- `<.search_everywhere>`, the next step on a list with no match. A
  `<.data_table>` searched with no match has it already.
- `<.table_toolbar search_name>`: what its search covers, when its noun doesn't
  say.

### Fixed

- On phones, a list's empty search box no longer prints "Search" over its
  placeholder when the list has views.

## [0.67.1] - 2027-01-02

A list's search on phones no longer shows the page's title through it.

### Fixed

- On phones, the page's title stays hidden while a `<.table_toolbar>`'s search
  holds words, not only while it has focus. It showed through the search once
  the keyboard was put away.

## [0.67.0] - 2027-01-02

A list's header on phones is two lines shorter and keeps every tool it had.

### Changed

- On phones, a `<.table_toolbar>` under a page's header takes no row of its own.
  The search, Filters (its count on the corner) and `:more` are icon buttons on
  the title's line; the search opens over the title, with Cancel. `:more` shows
  on phones now. The views are one outlined button on the column names' line,
  which opens a menu of them all.
- On phones, the page header's action with a plus (`hero-plus`, or an import's
  `hero-arrow-up-tray`), a button or a `<.dropdown_menu>`, floats at the bottom
  right, and the list's last row scrolls clear of it.
- On phones, a `<.section_nav variant="select">` right under `<.record_tabs>`
  is a Sections button at the end of their line.
- On phones, chips show only when they say something the view's name doesn't.

### Added

- `<.table_toolbar>`'s views take `group` (a section in the views menu), `own`
  (the keys of the filters the view set itself) and `saved`. Chips of the
  view's own filters are outlined on phones and added ones filled.
- `<.tab_nav>` with `--tab-nav-fold: 1` is always one button, and its `:tab`
  takes a `group`. A `<.chip_row>` chip takes a `tone`.

## [0.66.0] - 2027-01-02

### Changed

- A phone on its side: the page runs to both edges of the screen, behind the
  camera's cutout, with its words clear of it. A card as wide as the page is a
  band from edge to edge, as it is upright; cards side by side stay tiles.
- The dock is shorter there (44px), each page's name beside its icon, and as
  wide as its pages. `--dock-space` follows.
- A page header with tabs or filters under its title scrolls away there, as a
  list page's already did; pinned, it left little of the page to read.

### Added

- `--page-left`, `--page-right` (a phone's 16px gutters, past the cutout) and
  `--page-width`. Something of your own that runs edge to edge in `#main` takes
  `margin-inline: calc(-1 * var(--page-left)) calc(-1 * var(--page-right))`
  with the same padding, in place of `-1rem` and `1rem`.

## [0.65.3] - 2027-01-02

### Fixed

- Sheets, drawers, dialogs, the search and `<.command_menu>` slide or fade away
  when they close in Safari (and every browser on an iPhone), however they're
  closed; they were gone at once. On a phone, one the server removes while it's
  open slides away too. Nothing to change in an app.
- On a touch screen, a tap beside an open drawer, `<.command_menu>`, More or dropdown
  menu closes it and does nothing to what's behind it, nor does one while a
  panel is still on its way out.

## [0.65.2] - 2027-01-02

### Fixed

- `<.command>` on a phone: dragging its results puts the keyboard away and
  scrolls them. An iPhone could slide the search field off the screen instead.
  The page under an open dialog or picker stays still on phones.

## [0.65.1] - 2027-01-02

### Fixed

- The dock's highlight follows its button when the phone was turned back upright
  while another app was in front.
- A phone on its side: a full-screen sheet's close button stays clear of the
  cutout, `<.command>` leaves room for a result over an open keyboard, and a
  swipe past a page's end no longer slides it under Safari's bar.

## [0.65.0] - 2027-01-01

### Changed

- `<.sheet>` comes up from the bottom on phones, as `<.drawer>` does: full width,
  as tall as what's in it, and dragged down to close. With `phone="full"` it
  fills the screen and comes up from the bottom too. Wider screens keep the
  right panel.

### Fixed

- A phone on its side: `<.command>` and `phone="full"` dialogs and sheets fill
  the screen there too, and the whole dialog scrolls, so a field stays in view
  over the keyboard. In a `fill` page a swipe on the rows brings the list up to
  the whole screen first, then scrolls them.
- `<.app_shell>` in Safari on an iPhone: a page opened in a new tab with the
  phone on its side no longer runs under the camera's cutout.
- The dock's highlight comes back after the phone is turned while another app is
  in front.

## [0.64.0] - 2027-01-01

### Changed

- `<.app_shell>` on a phone on its side (a touch screen under 31.25rem tall) is
  the phone layout: the glass top row, the dock and the Menu sheet, not the
  sidebar. The top row scrolls away where a page header pins, a `fill` page
  scrolls until its list has the whole screen, and `<.command_menu>` opens as
  a drawer. An app's own rule that goes with the shell takes the same query:
  `(width >= 48rem) and (not ((height < 31.25rem) and (pointer: coarse)))`.

### Fixed

- `<.app_shell>` opened from an iPhone's Home Screen: the glass top row is no
  longer faded under the clock on a page whose title scrolls away.
- `<.app_shell>` on an iPhone: a page left slid up under the clock after the
  phone is turned goes back to its place.

## [0.63.0] - 2027-01-01

On phones `<.app_shell>`'s dock holds only pages, and the top row floats on
glass. Nothing changes from 48rem up.

### Added
- `home` on `<.app_shell>`: a Home button that starts the dock. Pass it, or the
  dock starts at Calendar.
- The page shown slides into the dock when it isn't Home, Calendar or Chat,
  under its nav item's `short` name and with its `solid_icon`, both optional.
- `<.app_shell_phone_title>`: an icon, a name and a line under it for
  `<:phone_header>`, alone or in a `<.command_menu>`'s trigger.

### Changed
- **Breaking (phones):** Search and Notifications moved from the dock to the top
  row, in one glass group with Get help. Their ids are the same.
- **Breaking (phones):** Menu is a round button apart from the dock.
- A `<.command_menu>` in `<:phone_header>` is glass and 44px tall: drop border,
  fill and height classes of your own from its trigger.
- On phones a `<.page_header>` with no actions and no `<:below>` scrolls away
  with the page; one with either stays pinned,
  unless it says otherwise with the new `pinned`.

### Fixed
- A phone on its side: `<.app_shell>`'s sidebar fill runs behind the camera's
  cutout instead of starting after an empty strip, and a browser that keeps the
  page clear of the cutout itself (Chrome on iPhones) no longer gets that room
  twice. Bottom drawers, toasts and the sign-in page stay clear of it too.
  `--safe-left` and `--safe-right` hold what's left to leave: use them in place
  of `env(safe-area-inset-left)` / `-right`.

## [0.62.1] - 2027-01-01

A fix for a phone's full-screen dialogs.

### Fixed

- **`phone="full"` on an iPhone**: tapping a low field slid the whole dialog up,
  its title and close button off the screen. The body now scrolls to the field
  instead, clear of buttons a form keeps in the body.

## [0.62.0] - 2027-01-01

Long forms and side panels can fill a phone's screen.

### Added

- **`phone="full"`** on `<.dialog>` and `<.sheet>`: below 40rem it fills the
  screen, with a close button beside a dialog's title, the actions above an open
  keyboard (buttons a form keeps in the body stay in reach too) and only the body
  scrolling. Opt in: without it, and on wider screens, nothing changes.

## [0.61.1] - 2027-01-01

Fixes to the phone's dock and full-screen command palette.

### Fixed

- **`<.command>` on an iPhone**: with few results and the keyboard open, a swipe
  on them scrolled the search and Cancel off the screen.
- **The dock's highlight** no longer fades out and back when a page lands, and a
  button's filled icon isn't blank for a frame the first time.

## [0.61.0] - 2027-01-01

On phones, the dock is a floating glass bar whose highlight moves as a native
app's does, and a command palette fills the screen.

### Added

- **`dock-scroll`**: a class for a scroll region of your own in a `fill` page (a
  calendar's grid). It runs behind the dock on phones and ends with room to
  scroll clear of it, as `<.data_table>` and `<.table scroll>` do on their own.
- **`--dock-space`**: the height the dock and the safe area under it take. Put
  something of your own fixed above the dock at `calc(1rem + var(--dock-space))`.

### Changed

- **`<.app_shell>`'s dock** floats above the home indicator on glass: what
  scrolls behind it shows through, blurred. It's solid with more contrast or
  less transparency asked for, or where the browser can't blur.
- **The dock's highlight** lifts under a finger, follows it along the dock, and
  slides to the button it lets go on; the button it's over has its icon filled
  in. It carries on across a page load, goes back when what a button opened
  closes, and moves without the slide under reduced motion.
- **The dock's buttons** are as wide as their names, so a long one
  ("Notifications") has the same room around it as the others.
- **A `fill` page's card** runs behind the dock on phones, where it stopped at
  it; a card with no table or `dock-scroll` region stops above it.
- **`<.command>`** fills the screen on phones, with a Cancel button beside the
  search and its results ending above the keyboard.

## [0.60.1] - 2027-01-01

On an iPhone, the app shell stays clear of the home indicator and the camera's
cutout.

### Fixed

- **`<.app_shell>` and `<.sheet>` on phones with a safe area**: the last of a
  page clears the dock with the home indicator under it, and on a phone turned
  on its side the shell and a sheet's content clear the camera's cutout. Safe
  areas are 0 until the page asks for the whole screen, so the root layout's
  viewport needs `viewport-fit=cover`:
  `<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />`.

## [0.60.0] - 2027-01-01

On phones, the app shell's quick actions sit in the dock, and every page is in
its Menu.

### Changed

- **Breaking: `<.app_shell>`'s phone dock holds actions, not pages**: Search,
  Calendar, Chat, Notifications (each when the shell has it) and Menu, in that
  order, within a thumb's reach. They were circles at the top of the screen.
  Their ids (`search-open-phone`, `calendar-open-phone`, `chat-open-phone`,
  `notifications-open-phone` and the badges) are unchanged. Menu opens the sheet
  More did, with every page; it's lit on a page the sheet holds and shows a dot
  while an item's `count` is above 0. Its id is `bar-menu` (was `bar-more`).
- **A disabled Chat** keeps its place in the dock, dimmed, and a tap shows its
  `tip` above it.
- **The phone's top row** is the `:phone_header` and, at its end, the Get help
  circle. A `<.command_menu>` in it (a brand and location picker) fills the row,
  its chevron at the end.

### Removed

- **Breaking: `<.app_shell>`'s `bar`** and the `short` label of a navigation
  item: no page sits in the dock. Delete `bar={…}` from your layout; a leftover
  `short` is ignored.

## [0.59.3] - 2027-01-01

The shell's Chat button can be disabled in place, with a tooltip that says why.

### Added

- **`<.app_shell chat={%{disabled: true, tip: "Coming soon"}}>`** keeps the
  Chat button where it is, dimmed, with no link or unread dot, in the sidebar
  and on phones. Its tooltip shows on hover, on keyboard focus and for two
  seconds after a tap or click, in the open sidebar too, and screen readers
  hear it with the name ("Chat, Coming soon"). The button no longer has to come
  and go as someone moves between workspaces with and without Chat. Without
  `disabled`, Chat renders as before.

## [0.59.2] - 2027-01-01

The page title keeps its size when a phone scrolls.

### Changed

- **The pinned page header on phones** (below 48rem) no longer shrinks its title
  to one smaller line or hides its badge once the page scrolls: the space it
  saved wasn't worth the shift. Scrolling adds only the line and shadow under
  the header. The title still stops at two lines, beside its actions.

### Removed

- `--sticky-top-shrink`, the margin `<.sticky_top>`'s hook kept for the height
  the title gave up. Nothing gives up height now.

## [0.59.1] - 2026-12-31

A card's edge in dark mode is softer.

### Changed

- **`--card-edge` in dark** goes from 22% of the foreground to 14%: still a step
  lighter than the lines inside a card, and now softer than the edge of the
  menus and dialogs that float above it, which stay at 22%. Stats, a card-style
  empty state, the sign-in card and a phone's edge-to-edge cards follow it.
  Light mode renders as before.

## [0.59.0] - 2026-12-31

In dark mode, a card has an edge you can see.

### Changed

- **Cards in dark** get a 1px ring at 22% of the foreground, the edge menus and
  dialogs have. A card is barely lighter than the page in dark and its shadow
  doesn't show there, so it blended in. A card inside a card or a dialog gets the
  quieter border colour, so edges don't stack up. Stats, a card-style empty
  state, the sign-in card and a phone's edge-to-edge cards have borders already,
  and theirs match. The ring takes no room, so nothing moves. Light mode renders
  as before.

### Added

- **`--card-edge`**, `--card-edge-nested` and `--card-border`: the ring, the ring
  of a card in a card or a dialog, and the border of those other card surfaces,
  for a brand theme to override.

## [0.58.0] - 2026-12-30

A bottom drawer drags closed, as a native one does.

### Added

- **Drag to close** on every bottom drawer: `<.drawer>`, the app shell's More
  sheet and `<.command_menu>` on phones. It follows the finger and the backdrop
  lightens with it; a downward flick, or a pull past a third of its height,
  closes it, and anything less settles back. A finger can start anywhere on
  the drawer (over a list, once that's at its top); a mouse takes the handle.
  Closing this way is the person's close, so `on_close` runs. Nothing to turn
  on. An app's own popover wearing `command-menu-panel` with
  `data-mode="drawer"` gets it too.
- **`--drawer-shown`** and `--drawer-speed`: set on a drawer while it's dragged
  (1 down to 0, and how long its backdrop takes). For the theme's use.

### Fixed

- **The More sheet's handle** shows when the sheet is taller than the screen;
  it was squeezed to nothing.

## [0.57.0] - 2026-12-30

In dark mode, what floats over the page has an edge you can see.

### Changed

- **Menus, pickers, popovers, dialogs, the command palette, sheets, drawers and
  toasts in dark**: the 1px edge goes from 10% to 22% of the foreground, and
  the ones with a ring get a deeper shadow. A popover is a card's own colour in
  dark, so over a card only the edge told them apart, at about 1.3:1; it's
  about 2:1 now. Light mode renders as before.

### Added

- **`--overlay-edge`**, `--overlay-border` and `--overlay-lift`: the ring, the
  border of sheets, drawers and toasts, and the extra shadow, for a brand theme
  to override. `ring-overlay-edge` gives an app's own floating panel the same
  edge in place of `ring-foreground/10`.

## [0.56.0] - 2026-12-30

A list says which of its columns drop first, and never squeezes one to nothing.

### Added

- **`<.data_table>`'s `<:col drop>`**: `drop={1}` goes first as the table
  narrows, then `2`, and `drop="never"` always shows. The table shows as many
  columns as fit its own width (a container query), so an open sidebar counts;
  `hide_below` goes by the window, which beside a sidebar left columns with no
  width of their own at zero. Every column in a table needs `drop` once one
  has it. `min` is the least width (rem) of a column with no `w-*`.
- **`<:col with_dropped>`**: the slot gets `{row, dropped}`, and
  `{dropped.("Owner")}` on an element shows it only while that column is
  dropped. Tables that use `hide_below` render as before.

## [0.55.0] - 2026-12-30

The app shell takes a Chat button, with a dot while something is unread.

### Added

- **`<.app_shell chat>`**: `chat={%{navigate: ~p"/chat", unread: true}}` (or
  `patch` / `href` / `phx-click`) puts a Chat button between Calendar and
  Notifications, in the sidebar, the rail and the phone's top row. `unread`
  shows a dot and says so in the label; `active` marks it the current page;
  `label` renames it. Without it nothing changes.

## [0.54.3] - 2026-12-29

The buttons over a list's ticked rows have the same space above and below.

### Fixed

- **`<.data_table>`'s bulk bar**: its buttons nearly touched the line under
  them. They're 27px tall now, with 6px above and 6px below. The bar is as
  tall as the header it covers, as before, so ticking a row moves nothing.

## [0.54.2] - 2026-12-28

A picker's label looks and sits like a text input's.

### Fixed

- **`<.label>`** is the same as an `<.input>`'s label: muted, 20px tall and a
  block of its own. It was inline and in the full text colour, so a wrapper's
  `space-y-*` gap did nothing and a `<.select>` or `<.combobox>` beside an
  `<.input>` sat about 5px higher than it. In a `flex flex-col gap-1.5` (or
  `space-y-1.5`) wrapper the two now line up; a long label wraps.
- **`<.date_field>`, `<.time_field>`** take the same label, 6px over the
  control (it was 8px), and a **`<.radio_group label>`** takes its colour.

## [0.54.1] - 2026-12-24

On a phone, a list's table runs down to the bottom dock.

### Fixed

- **`<.app_shell fill>` on a phone**: a list's table stopped 32px above the
  bottom dock, with a strip of page under it. Now it runs down to the dock,
  the phone's bottom safe area included, and its last row still scrolls clear.
  Pages that scroll as a whole, and a chat page with its composer at the
  bottom, keep the room above the dock.

## [0.54.0] - 2026-12-22

A heatmap on a phone keeps its row labels in view.

### Changed

- **`<.chart>` heatmap on a phone**: while the grid scrolls sideways, its row
  labels (Mon to Sun) stay at the start and the cells scroll under them, so
  every row still says which day it is at the end of the row. A cell the
  arrow keys reach stops beside the labels, never under them, and the
  active cell's ring rises over them. Where the whole row fits, nothing
  moves: the labels and their 0.5rem gap are where they were.

## [0.53.0] - 2026-12-22

A chart's tooltip on a phone closes when the page scrolls.

### Fixed

- **`<.chart>` tooltips on touch**: a tapped chart's tooltip stayed on
  screen however far the page scrolled, and tapping another chart opened a
  second one beside it. Now one tooltip shows at a time: a scroll closes it
  (it stays closed while the scroll's touch moves on, until the next tap), and
  so does a tap anywhere else. A tooltip opened with the keyboard follows its
  point through a scroll instead. With a mouse nothing changes: a tooltip
  still goes when the pointer leaves the chart.

## [0.52.0] - 2026-12-22

A heatmap on a phone shows there's more of the row to scroll to.

### Changed

- **`<.chart>` heatmap on a phone**: while the grid scrolls sideways and
  more of the row is off to the right, its right edge fades into the card,
  so it no longer looks as if the day ends there. The fade goes as the
  scroll reaches the end, never covers the legend and never takes a tap. A
  heatmap with room for its whole row has none, so wider screens are
  unchanged. Browsers without scroll-driven animations just scroll, as
  before.

## [0.51.0] - 2026-12-21

A sidebar item can show how many wait on its page.

### Added

- **`<.app_shell>` item counts**: an item in `nav` takes an optional
  `count` ("Review queue 7"). The open sidebar shows it as a small pill at
  the row's end, in the tab count's look (on the current row it takes the
  page's fill); the label truncates, the count never. The rail and the phone
  dock keep it quiet: a dot on the icon's top-end corner, with the number in
  the rail's tooltip ("Review queue (7)"). The More sheet shows the pill at
  the row's end. The item's label says it ("Review queue, 7"). Nothing shows
  at 0, `nil` or without a count; above 99 it reads "99+". Items without a
  count render as before.

## [0.50.0] - 2026-12-21

Pages fit a phone: card headers wrap, the pinned page header takes less of
the screen, record tabs keep their names, fields don't zoom, and cards run
edge to edge.

### Changed

- **A card's header wraps** (`<.table_card>`): the title and the actions
  share a line while the title keeps 14rem; narrower, the actions move under
  the title instead of squeezing it to a word a line and pushing the page
  sideways. Wide screens are unchanged.
- **The page header on phones** (below 48rem): the actions always share the
  title's line and the title stops at two lines with an ellipsis. Once the
  page scrolls, the pinned title shrinks to one 18px line and the badge
  hides; `<.sticky_top>`'s hook keeps the height it gave up as margin under
  the header, so the content doesn't jump. From 48rem it is as before.
- **Record tabs keep their names**: in a `.record-tabs-bar` the tabs no
  longer shrink; the `<:trailing>` switch gives way, folding into its menu.
- **Fields are 16px on phones**: below 48rem text inputs, selects and
  textareas use 16px text (shadcn's `text-base md:text-sm`), so a phone's
  browser doesn't zoom into a field it focuses.
- **Cards run edge to edge on phones**: below 40rem a card in the app shell's
  page is a full-width band with 16px inside (a 1px line above and below, no
  corners or shadow). Number cards and linked cards stay tiles, with 16px
  inside; a card in a card keeps its corners.

### Added

- **`short_placeholder` on `<.table_toolbar>`** (default "Search"): beside
  views on phones the search box is narrow, so while empty it shows this
  instead of `placeholder`.
- **Phones** in the usage rules: how a page stays usable at 375px.

## [0.49.2] - 2026-12-16

A data table's last column is right-aligned at every width.

### Fixed

- **`<.data_table>`**: the rightmost column shown is right-aligned at every
  width, header and cells, with its sort arrow before the label. A last
  column with `hide_below` `md`, `lg` or `xl` stayed left-aligned once it
  showed: the rule undoing a narrower width's alignment outweighed it.

## [0.49.1] - 2026-12-14

The app shell's Calendar button shows as selected on its own page.

### Fixed

- **`<.app_shell calendar={%{…, active: true}}>`**: `active` set
  `aria-current="page"` but the button was drawn the same as Search. Now the
  current Calendar button is filled and borderless like the selected sidebar
  row, with the solid calendar icon, in the sidebar, the rail and the phone
  header. In dark the fill is a step past `--accent`, since the outline
  buttons already sit near it (new token `--shell-current-button`).

## [0.49.0] - 2026-12-14

The app shell's top row can show Search, Calendar and Notifications as three
icon buttons.

### Added

- **`<.app_shell calendar>`**: `calendar={%{navigate: ~p"/appointments"}}` (or
  `patch` / `href` / `phx-click`; optional `label`, default "Calendar", and
  `active`) puts a Calendar button between Search and Notifications. With it
  the sidebar's top row is icon buttons of equal width: Search shows only its
  magnifying glass (its label and tooltip still name it and its shortcut),
  then Calendar, then the bell. The rail stacks them in that order; on phones
  Calendar is a circle between the search and notifications circles. Ids:
  `calendar-open`, `calendar-open-phone`. Without `calendar` the shell renders
  as before.

## [0.48.0] - 2026-12-12

The app shell's account button and menu can show the person's photo.

### Added

- **`avatar` in `<.app_shell>`'s `person`**: a photo's URL. With one, the
  account button (in the sidebar and the collapsed rail), the account menu's
  heading and the More sheet's heading draw `<.avatar>` with the photo, at
  the size the initials have (32px). Without one (`nil` or left out), the
  initials stay as before.

## [0.47.0] - 2026-12-11

Record tabs sit on the pinned header's bottom edge, and can carry a switch
for the open tab at the right end of their line.

### Added

- **`<:trailing>` on `<.record_tabs>`**: something on the tabs' line, at its
  right end and outside the tablist, such as a `<.tab_nav>` of the open
  tab's views (an Activity tab's Highlights and All). The line is then the
  bar's (`.record-tabs-bar`); short of room, the tabs truncate and the tab
  nav folds into its More menu. Without the slot the markup is as before.

### Changed

- **Record tabs are the pinned header's bottom edge**: as the last part of a
  `<.page_header>`'s `<:below>` (or followed only by a section list's
  select, from `lg` where the select is hidden), the header keeps no space
  under the tabs, their line runs edge to edge, and a stuck header draws no
  line of its own under it (its shadow stays). Before, the header kept 8px
  under the tabs and drew a second line once stuck. Any other `<:below>` (a
  table toolbar) keeps its space and line. A browser test checks both.

## [0.46.2] - 2026-12-10

A chip's × takes its filter off: it sends only what `on_remove` says,
without the button's own empty value.

### Fixed

- **A chip's × sends only what `on_remove` says**: LiveView adds a clicked
  button's own `value` (`""`) to every push it sends, so the × on a
  `<.table_toolbar>` chip sent `dt:unfilter` with `%{"key" => key, "value" => ""}`
  instead of `%{"key" => key}`. A handler with the documented "one value's ×"
  clause first took it for a value of a stack, removed nothing, and the
  filter stayed on. Every `<.chip_row>` × (a chip's, a stack's and each
  value's) now runs its `on_remove` from the chip's label (`JS.exec`), so the
  push carries exactly its own payload. An event name still works: it runs as
  `JS.push(name)`.

### Upgrading

- Nothing to change in handlers. `Phoenix.LiveViewTest` doesn't run `JS.exec`,
  so a test that clicks a chip's × (`element("… [data-chip-remove]") |>
  render_click()`) now pushes nothing: send the event instead
  (`render_click(view, "dt:unfilter", %{"key" => "status"})`).

## [0.46.1] - 2026-12-10

A dialog keeps a margin above and below it, its header and buttons stay on
screen while only its body scrolls, and a ⋯ menu inside a dialog stays open
on the first click and runs the item you choose.

### Fixed

- **Dialogs keep a margin and their header and footer**: a tall `<.dialog>`
  ran from the window's top edge to its bottom edge, and the whole box
  scrolled, title and buttons included. A dialog now keeps a margin above and
  below it (16px on phones, the alert dialog's side margin; 32px from `sm`),
  its title and description stay at the top and `<:actions>` at the bottom,
  and only the body between them scrolls, with a 1px line while content is
  under the header or footer, as in a sheet. The buttons have 12px under
  them, as between the line and them (24px before), so every dialog's footer
  is 12px shorter; everything else in a short dialog lays out as before. `<.alert_dialog>` keeps the same margin, and anything in its
  inner block scrolls between the header and the buttons. The raw recipe is
  `.modal-box.dialog-box` with `.dialog-header`, `.dialog-body` and
  `.modal-action.dialog-footer`; a plain centred `.modal-box` keeps the
  margin too.
- **A ⋯ menu in a dialog stays open**: a `<.dropdown_menu>` inside a dialog
  closed the moment it opened on a first click, because the check for its
  trigger scrolling out of view hit-tested the trigger, which daisyUI makes
  ignore the pointer while the menu is open. The menu now stays open, follows
  its trigger as the dialog's body scrolls and still closes once the trigger
  scrolls out of view.
- **Choosing an item in a dialog's ⋯ menu**: pressing an item moved focus
  from the trigger to the menu, and for that moment daisyUI's rule hid the
  menu (it shows only while focus is inside), so focus went to the page, the
  menu vanished and the click landed on what was behind it: the item's
  `phx-click` never ran. A dropdown's content open above a dialog now shows
  until the package closes it, so the click runs, and `close_on_select`
  closes the menu after.

## [0.46.0] - 2026-12-10

A combobox or select can end its list with an action row, such as Manage
labels opening a dialog: pinned below the options, reached by the arrow keys,
a button to screen readers, and it never changes the value.

### Added

- **Action row on a combobox or select**: `<:action>` ends the list with a
  row that runs an action instead of choosing a value, such as Manage labels
  opening a dialog (`<:action icon="hero-cog-6-tooth"
  phx-click={show_modal("manage-labels")}>Manage labels</:action>`). It sits
  under a line below the options and the Clear row, like shadcn's command
  footer, and stays while the person searches or scrolls the list. The arrow
  keys reach it after the last option and Enter runs it; screen readers hear
  a button, not an option; on touch it's 44px like the other rows. Choosing
  it closes the list, returns focus to the trigger and runs its `phx-click`
  (an event or a `JS`, with `values` and `phx-target`); the value never
  changes. `disabled` switches it off, and a dead view opens a dialog with
  `commandfor` + `command="show-modal"`. Pickers without it render as before.

## [0.45.3] - 2026-12-10

The command palette highlights the row the arrow keys are on, in apps as in
the docs, and a test keeps the JS from using classes apps don't have.

### Fixed

- **Command palette highlight**: `<.command>` (the search included) marked
  the row the arrow keys are on with `bg-accent text-accent-foreground`,
  Tailwind utilities written only in `shadcn-daisyui.js`. Apps only generate
  utilities found in the package's `lib`, which never uses `bg-accent`, so in
  an app that didn't use it itself the active row had no fill: only the row
  under the mouse showed. The row now gets `.is-active`, the theme's own
  highlight (as `<.command_menu>` already did), with `aria-selected` as
  before. A browser test checks the fill with the theme alone.
- **Old data table showcase**: the `[data-datatable]` markup the docs showed
  before 0.22.0 got its filter's separator line and its right-aligned,
  tabular amounts from utilities in the JS; they're the theme's
  `.dt-facet-separator` and `.dt-amount` now. It looks exactly as it did in
  the docs.

### Changed

- The calendar no longer puts the unused `cal-month` class on each month
  (added in 0.45.2, never styled).
- A test (`js_classes_test.exs`) fails when the JS sets a class that is
  neither a theme rule nor mentioned in `lib`, the cause of this fix and of
  0.45.2's.

## [0.45.2] - 2026-12-10

A calendar's month arrows sit beside the month again in apps, not above it
and under the last week.

### Fixed

- **Calendar header**: the previous and next arrows of `<.calendar>`,
  `<.date_picker>`, `<.date_field>`, `<.date_range>` and `<.range_calendar>`
  were placed with Tailwind utilities written in `shadcn-daisyui.js`
  (`absolute`, `left-1`, `sm:flex-row`, …). An app only scans the package's
  `lib` for classes, so where it didn't use them itself they didn't exist: the
  previous arrow sat above the month and the next one under the last week. The
  header is now the theme's own `.cal-*` rules: the previous arrow on the left,
  the month and year centred, the next arrow on the right, on one line (2rem
  arrows over the Su and Sa columns; over the first and last month when two
  show). A browser test checks every calendar, one in a dialog included, with
  no Tailwind utilities on the page.

## [0.45.1] - 2026-12-09

An empty checkbox or radio has a border people can see, in light and dark.

### Fixed

- **Checkbox and radio border**: an empty `.checkbox` (an `<input>` or a drawn
  `<span class="checkbox">`) and `.radio` drew their border in `--input`, a
  text field's border, about 1.2:1 on white and as faint on a dark card. They
  now draw it in a new token, `--control-border` (the foreground mixed 55% into
  the background, restated per theme scope so a brand inherits it): at least
  3:1 on the page, cards and muted or hovered rows (light about 5.3:1 on white
  and 4.8:1 on muted, dark about 5.2:1 on the page and 3.9:1 on muted).
  Ticked, mixed and checked boxes keep `--primary`, focus and disabled are
  unchanged, and text fields keep `--input`. A brand can override
  `--control-border`. A browser test measures it.

## [0.45.0] - 2026-12-08

A chart can show a second measure as a line on a right-hand axis, styled
like the first.

### Added

- **Second value axis**: a dataset with `yAxisID: "y1"` (a line over bars,
  say people over views) gets its own axis on the right, drawn like the
  first: muted, compacted ticks in its own `ticks.format`, no border, and no
  grid lines of its own. The line draws over the bars, the legend key is a
  line, and the legend and tooltip keep the datasets' order, each value in
  its own axis's format. The chart rules now allow a second axis for a
  second measure (two at most), as bars and a line.

## [0.44.1] - 2026-12-07

A heatmap's highlighted cell shows its whole outline, and a heatmap fills
its chart's width without being asked.

### Fixed

- **Heatmap outline**: the cell under the pointer or the arrow keys sits
  over its neighbours, so the cell after it and the row below no longer
  cover parts of its ring. The lift stays inside the heatmap (its box is
  isolated), so it never rises over a page's sticky bars, and the ring stays
  whole on the first and last row and column, a phone's scrolled grid too
  (the box keeps 3px of scroll padding).
- **Heatmap width and height**: the grid fills the chart's width wherever
  the chart sits, a flex row included, so `canvas_class="w-full"` is no
  longer needed. A height in `canvas_class` (`h-56`) no longer applies to a
  heatmap: it cut off the last rows and the ticks, and a heatmap is as tall
  as its rows. Canvas charts are unchanged.

## [0.44.0] - 2026-12-07

A heatmap for when in the week: `<.chart>` takes `type: "heatmap"`, a grid
of weekday by hour (or any two categories) shaded in one series colour, with
the chart kit's tooltip, keys and clicks.

### Added

- **Heatmap**: `<.chart config={%{type: "heatmap", …}}>`. `data.labels` are
  the columns, `data.yLabels` the rows, and the one dataset's `data` a row
  of numbers per row (`nil` for no value). The component renders the grid
  and the theme shades it: each cell is the series colour (`chart-1`, or the
  dataset's `color` token) at 25, 50, 75 or 100% - the quarter of the top
  value it reaches (`options.max` fixes the top) - zero a muted cell and a
  missing value an outline, with a scale under it (0, a swatch per level,
  the top; `plugins.legend.display: false` hides it). `data.yTitles` /
  `xTitles` give the tooltip and the table long names ("Monday, 9 AM"), and
  `options.scales.x.ticks.every: 3` puts a tick on every third column.
  The `ShadcnChart` hook gives it the kit's tooltip (title, then a key in
  the cell's shade, the dataset's name and the value: "Views 12") in the
  top layer, the arrow keys (columns and rows, Home / End to a row's ends,
  Ctrl+Home / Ctrl+End to the first and last cell) with the polite live
  region, and `on_click` (`key` the column's, from `data.keys`; `series`
  the row's, from `data.yKeys`; `index` the column). `label` and the hidden
  table of numbers work as for every chart; `format` writes the tooltip's
  values too. Cells are 2rem high and never narrower than 1.75rem, so on a
  phone the grid scrolls sideways (the arrow keys bring a cell into view).
  New data fades in over 300ms, at once under reduced motion; a theme
  change is instant. Usage rule: "When in the week" -> heatmap in
  `usage-rules/styles-charts.md`; the docs' Chart page and `/lab/charts`
  show one.

## [0.43.3] - 2026-12-07

A chart's hidden title no longer shows over the chart in Safari.

### Fixed

- **Chart table hiding**: `<.chart>`'s table of numbers for screen readers
  is now hidden by an `sr-only` div around it, not by `sr-only` on the
  `<table>` itself. A table's `overflow` and `clip-path` apply to the table
  box, and its `<caption>` sits outside that box, so Safari could paint the
  caption (the chart's `label`) over the bar. Screen readers still read the
  table and its caption as before; nothing changes for apps.

## [0.43.2] - 2026-12-05

The app shell's account menu puts the same 4px between its rows as the
sidebar does, so a hovered row no longer touches the one below it.

### Fixed

- **Account menu spacing**: the rows of `<.app_shell>`'s account menu (the
  theme row included) sit 4px apart, as the sidebar's navigation rows do, so
  a hovered row's highlight (Collapse sidebar, say) no longer touches the
  Theme row's toggle. Separators keep their own 4px above and below, so no
  gap doubles up there. Items and their order are unchanged. The phone's
  More sheet keeps its 44px account rows flush, as its navigation rows are.

## [0.43.1] - 2026-12-05

A select's list in a dialog hangs over the dialog's edge instead of making
it scroll.

### Fixed

- **Pickers in a dialog**: `<.select>`, `<.combobox>`, `<.date_picker>`,
  `<.date_range>` and `<.time_picker>` open their panel in the browser's top
  layer (`popover="manual"`), so a `<.dialog>`'s box, a sheet's body or an
  overflow-hidden card no longer clips it or scrolls to make room. The panel
  is placed from the trigger: below it (as wide as it, for a select or
  combobox), above it when there's more room there, inside the window, its
  height capped to the room it has. It follows the trigger as the dialog or
  page scrolls, closes once the trigger is out of view or its dialog closes,
  and stays open through a LiveView patch. It stays in the picker's DOM, so
  keys, focus, a click outside, single and `multiple` work as before. Esc
  closes the list and leaves the dialog open, also when focus isn't on the
  trigger (Safari doesn't focus a clicked button).
- **Dropdown menus in a dialog**: a `<.dropdown_menu>` or `<.popover>` inside
  a `<dialog>` (dialog, sheet, drawer) floats its content the same way
  (end-aligned for `align="end"`); Esc closes it and leaves the dialog open.
  Outside dialogs dropdowns are unchanged. `<.command_menu>` already opened in
  the top layer.
- Docs: a "In a dialog" example on the Select page (two `multiple
  full_width` selects in a `<.dialog>`); the HTML recipes carry
  `popover="manual"` on their panels. Markup without it still works: the JS
  adds it.

## [0.43.0] - 2026-12-04

A footer row under My requests and an outlined account menu in the app shell.

### Added

- **`<:footer_item position="below_requests">`** on `<.app_shell>`: the row
  goes right under the My requests row (and its Get help button), above
  "Collapse sidebar"; in the collapsed rail it's the icon under them, and in
  the phone's More sheet the row after My requests. Without `requests` it
  takes that row's place. `position="top"` (or no `position`) keeps a row
  where footer items have always been, at the top of the footer, so apps
  that don't opt in see no change. Use it for What's new.

### Changed

- **The account menu's trigger is outlined** like the heading at the top of
  the sidebar (`<.app_shell_heading>`, the location picker): the same 1px
  border, radius, 8px padding, 48px height and hover, in light and dark. In
  the collapsed rail only the initials show, unframed like the heading's
  tile. The footer is 8px taller.

### Notes

- Get help landing on the line under My requests: the shell's markup arrived
  before its stylesheet. A page open across the deploy that added the row
  (the LiveView reconnects to the new server and patches in the new markup,
  or a rolling deploy serves the page from an old server and the socket from
  a new one) keeps the stylesheet it loaded, which has no rules for the row,
  so the row lays out as a block and the button wraps. The "new version"
  toast's Reload (or a refresh) loads the matching stylesheet. With matching
  CSS the row never wraps, cold or cached; nothing in the package changed for
  it. 0.43.0's own changes read fine under 0.42.0's stylesheet until the
  reload: What's new is an ordinary footer row, and the account trigger is
  just unoutlined.

### Upgrading

- Move the pin to `tag: "v0.43.0"`. Nothing else has to change. To put a
  footer row under My requests, move it to a `<:footer_item ...
  position="below_requests" />`.

## [0.42.0] - 2026-12-04

A My requests row and a Get help button in the app shell.

### Added

- **`<.app_shell requests>`**: `requests={%{navigate: ~p"/requests", unread:
  @unread_replies}}` (or `patch` / `href` / `phx-click`; optional `label`,
  default "My requests", `icon`, default `hero-inbox`, and `active: true` on
  its own page) puts a "My requests" row in the sidebar footer, right above
  "Collapse sidebar", and a row in the phone's More sheet after the footer
  items. `unread` above 0 shows the bell's count pill at the row's end (on
  the icon's corner in the collapsed rail; "99+" above 99) and the row's
  label says it ("My requests, 2 unread").
- **`<.app_shell help>`**: `help={%{"phx-click": show_modal("get-help")}}`
  (or `navigate` / `patch` / `href`; optional `label`, default "Get help")
  puts a square Get help button, a question mark styled like the bell, right
  of the My requests row, with the tooltip and label "Get help". The rail
  stacks it under the row; on phones it's a third circle in the pinned top
  row after search and the bell. The app builds the dialog it opens.
- Each works on its own; without them the shell renders as before. Ids:
  `requests-open`, `requests-badge`, `help-open`, `help-open-phone`,
  `requests-open-phone`, `requests-badge-phone`.
- Docs: a My requests and Get help section in the App shell guide, with a
  preview of the collapsed rail; the previews' My requests opens a sheet and
  Get help a dialog.

### Upgrading

- Move the pin to `tag: "v0.42.0"`. Nothing else to change. With a third
  circle in the phone's top row, give the `:phone_header`'s text `min-w-0
  truncate` so it shortens instead of pushing the circles off the screen.

## [0.41.1] - 2026-12-04

A long page title fits on a phone.

### Fixed

- `<.page_header>`: on a phone a long title no longer runs past the screen.
  The title still stays on one line whenever it fits and never truncates;
  when it doesn't fit, its badge drops under it and the title wraps onto more
  lines (a single word wider than the screen breaks). v0.39.0 kept it on one
  line at any width, so a title of about 20 characters overflowed a 375px
  phone.

### Upgrading

- Move the pin to `tag: "v0.41.1"`. Nothing else to change; check pages
  with long titles on a phone, where the title now wraps and its badge sits
  under it.

## [0.41.0] - 2026-12-04

A notifications button beside Search in the app shell, with an unread count.

### Added

- **`<.app_shell notifications>`**: `notifications={%{navigate: ~p"/notifications",
  unread: @unread}}` (or `patch` / `href` / `phx-click`, and an optional
  `label`, default "Notifications") puts a square bell button right of
  Search in the open sidebar. Search fills the rest of the row and drops its
  ⌘K hint (the shortcut still works and the tooltip still names it). The
  collapsed rail stacks them, Search on top, both with tooltips on the right;
  phones get a bell circle beside the search circle. `unread` above 0 shows
  the count in a pill on the button's top-end corner ("99+" above 99) and
  the `hero-bell-alert` icon, and the button's label carries it
  ("Notifications, 3 unread"); at 0 there's no pill. Assign a new count and
  the LiveView patch updates it in place. Ids: `notifications-open`,
  `notifications-badge`, `notifications-open-phone`,
  `notifications-badge-phone`. Without `notifications` the shell renders as
  before.
- Docs: a Notifications section in the App shell guide, and the previews'
  bell opens a Notifications sheet.

### Upgrading

- Move the pin to `tag: "v0.41.0"`. Nothing else to change. To use it, pass
  `notifications` to `<.app_shell>` and take Notifications out of the
  account menu's `:account_item`s.

## [0.40.1] - 2026-12-04

An avatar's initials size with the avatar.

### Fixed

- `<.avatar>`: the initials follow the avatar's width instead of a fixed
  14px. With no text size in `class` the avatar picks one that fits: 10px at
  `w-6`, `text-xs` at `w-8`, `text-sm` at `w-10` (the default, as before)
  and `text-base` from `w-12` (`size-*` too). A text size in `class` beside
  the width wins (`class="w-6 text-xs"`): it lands on the sized element and
  the initials inherit it - before, the initials' own `text-sm` beat it.
  Avatars in `<.avatar_group>` and `<.message>`'s `<:avatar>` follow the
  same rule.

### Upgrading

- Move the pin to `tag: "v0.40.1"`. Avatars at the default `w-10` look the
  same. Smaller and larger ones get smaller and larger initials; add a text
  size beside the width to keep the old 14px (`class="w-6 text-sm"`).

## [0.40.0] - 2026-12-04

The date picker binds to a form, and a date field joins the time field on
record pages.

### Added

- **`<.date_picker>` binds to a form**, like `<.time_picker>` and
  `<.select>`: `field={@form[:due_on]}` (or `name` + `value`, a `Date` or an
  ISO string) renders a hidden input that posts an ISO `YYYY-MM-DD`, which an
  Ecto `:date` field casts. The trigger shows the date ("October 4, 2026") or
  the placeholder while it's blank; every pick dispatches `input` + `change`,
  so `phx-change` fires, and a `date-change` event with `%{value}` bubbles
  from the root. A bound picker has a Clear button in its popover that posts
  `""` (`clearable={false}` drops it). `min` / `max` (a `Date` or an ISO
  string) keep the days outside them from being picked (they show,
  `aria-disabled`). The open popover and the label survive LiveView patches,
  and a changed server value wins (a reset after save). New attributes:
  `full_width` (44px trigger on touch), `disabled`, `aria-label`,
  `aria-labelledby`; the trigger takes the field's id, so `<label for>`
  names it, and a used field with errors marks it `aria-invalid`.
- **`<.date_field>`**: a labelled `<.date_picker>` bound to a form field
  (`id`, `field`, `label`, `min` / `max`, `clearable`): the label above, the
  picker full width with "Not set" and Clear, and the field's errors under it
  once used or submitted - the date counterpart of `<.time_field>`.
- Docs: a form example and props on the Date Picker page, a Date Field page,
  and a delivery date on the lab record page (`/lab/data-table/:id`).

### Changed

- `<.date_picker>`'s width moved from the `class` default (`w-60`) to a
  fallback: with no `class` it is still `w-60`; a `class` of your own replaces
  it as before. Existing unbound pickers render as they did, plus
  `role="dialog"` on the popover and `aria-haspopup` / `aria-expanded` on the
  trigger from the server (the hook already set them).
- The usage rules drop "`<.date_picker>` is not form-bound yet": a date in an
  app's form is `<.date_field>` or `<.date_picker field>`.

### Upgrading

- Move the pin to `tag: "v0.40.0"`. Nothing else to change. To use it, replace an
  `<.input type="date">` with `<.date_field id="…" field={@form[:due_on]}
  label="Due" />` (or `<.date_picker field>` beside a label of your own).

## [0.39.0] - 2026-12-03

Pills stay on one line, page titles are never cut off, and cards drop their
border for a shadow only.

### Changed

- Badges (pills): never wrap. Every `.badge` is one line at any width.
- `<.page_header>`: the title is one line and never truncates - no `…`, no
  shrinking. Actions that don't fit beside it wrap to their own line, at any
  width (before, from 640px up, the title shrank and was cut off instead).
- Cards: no border, only the `shadow-sm` shadow. Applies to every `.card`
  (and so to every component built on one).

### Upgrading

- Move the pin to `tag: "v0.39.0"`. Nothing else to change; check pages
  with long titles and many header actions, where the actions now drop to
  the next line.

## [0.38.2] - 2026-11-19

The app shell's sidebar footer puts the environment badge above the
"Collapse sidebar" row, in every app.

### Changed

- App shell: the sidebar's footer puts the `environment` badge above the
  "Collapse sidebar" row, so it reads `:footer_item`s, the badge, "Collapse
  sidebar", then the account menu, in every app. Nothing to opt into. The
  rail is unchanged (it hides the badge; the toggle stays its Expand button),
  and `collapse_row={false}` with the account menu's `sidebar_toggle` works
  as before (the badge sits right above the account menu).

### Upgrading

- Move the pin to `tag: "v0.38.2"`. Nothing else to change.

## [0.38.1] - 2026-11-19

In light mode the active tab stands out from its row: tab rows have a fill
of their own, `--tab-list-background`, a step darker than muted. Dark mode is
unchanged.

### Fixed

- Tabs: in light mode the active tab stands out from its row. The row
  (`.tabs-box`: `<.tabs>`, `<.tab_nav>`, a list page's views) was `--muted`
  (`oklch(0.97 0 0)`), so the white active tab sat on it at about 1.09:1,
  set apart only by its soft shadow. The row now has a token of its own,
  `--tab-list-background`, a step darker in light (`oklch(0.922 0 0)`, the
  chips' fill: 1.26:1 against the active tab), with inactive tab text still
  at 4.87:1. Dark is unchanged (`--muted`; its active tab has a border).
  Brand themes can override it, as `--chip-background`.

### Upgrading

- Move the pin to `tag: "v0.38.1"`. Nothing else to change. A brand theme that
  wants another row colour sets `--tab-list-background` in its light block;
  keep the inactive tab text at 4.5:1 on it.

## [0.38.0] - 2026-11-19

A searchable dropdown for long grouped lists: `<.command_menu>`, shadcn's
Popover + Command combobox. A search box over grouped rows, some nested
under others (a brand's locations), filtered across every level as you type,
anchored to its trigger in the top layer and a drawer on phones. The app
shell's heading can now be its trigger (`<.app_shell_heading as="button">`).
Nothing changes for existing markup.

### Added

- `<.command_menu>`: a searchable dropdown for long grouped lists, shadcn's
  Popover + Command combobox (a brand and location switcher, a team picker).
  A search box, focused when it opens, over grouped rows; `parent` nests a row
  under another (a brand's locations, up to four levels), `current` puts a
  check on the chosen row (and opens the menu there), `description`,
  `keywords` and `icon` fill a row, and rows run `phx-click`, go somewhere
  (`navigate` / `patch` / `href`) or submit a form, with opt-in `confirm` and
  `disabled`, like `<.command>` items. Typing filters every level: a row
  shows when each word starts a word of its own text or its parents', so a
  location's name shows it under its brand (muted, for context) and a
  brand's name shows it with its locations; accents and case don't matter,
  and the number of results is announced. It opens in the top layer below
  its trigger (`side="right"`: beside it), flips above or to the left when
  there's more room there, stays in the window and follows the trigger as
  the page scrolls; below 48rem it's a bottom drawer with 44px rows. Keys:
  Enter / Space / arrows on the trigger, arrows, Page Up / Down, Enter and
  Esc in the search; ARIA as a dialog with a combobox over a listbox. Quick
  with several hundred rows. Needs `id` and the new `ShadcnCommandMenu` hook
  (in `Hooks`; dead views: `initShadcnDaisyui()`).
- `<.app_shell_heading as="button">` renders the sidebar heading as a button,
  so it can open a `<.command_menu trigger_id="…">`.
- Docs: a Command Menu page (Actions), and `/lab/command-menu` in the docs
  app, a few hundred rows in a LiveView.

### Upgrading

- Move the pin to `tag: "v0.38.0"`. The `ShadcnCommandMenu` hook comes with
  `Hooks` (dead views: `initShadcnDaisyui()`), so `app.js` needs no change.
  To replace a dropdown that opens a `<.command>` dialog (a brand or location
  switcher): build the rows in Elixir (each child right after its parent,
  `parent` = its id), render them with one `:for` in a `<.command_menu>`, and
  make the trigger its `<:trigger>` or, in the sidebar header,
  `<.app_shell_heading id="…" as="button" chevron>` with
  `trigger_id="…" side="right"` on the menu.

## [0.37.0] - 2026-11-19

An app can keep the sidebar toggle in the account menu instead of the
sidebar's footer: `collapse_row={false}` on `<.app_shell>` leaves out the
"Collapse sidebar" row (the collapsed rail keeps its Expand button), and a
self-closing `<:account_item sidebar_toggle />` is the toggle in the menu.
Nothing changes for apps that set neither.

### Added

- App shell: `collapse_row={false}` leaves the "Collapse sidebar" row out of
  the open sidebar, for an app that keeps the toggle in the account menu. The
  collapsed rail keeps the row's icon as its Expand button, so the rail can
  always be opened again; Cmd/Ctrl+B and the grab strip work as before. Apps
  that don't set it see no change.
- App shell: an account item with `sidebar_toggle` (self-closing,
  `<:account_item id="sidebar" sidebar_toggle />`) is the sidebar toggle in the
  account menu: "Collapse sidebar" or "Expand sidebar" as the sidebar is, with
  its ⌘B hint. It's left out of the phone's More sheet (phones have no
  sidebar), and a `divider` on it moves to the item after it there.
- Docs: the App shell guide shows the toggle and What's new in the account menu.

### Upgrading

- Move the pin to `tag: "v0.37.0"`. No other change is needed. To move the
  toggle into the account menu, set `collapse_row={false}` and add
  `<:account_item id="sidebar" sidebar_toggle />` where it should sit; don't
  add your own `toggle_sidebar()` item (it would read "Collapse" in the rail
  and show on phones).

## [0.36.1] - 2026-11-18

The app shell's sidebar shows which page you're on in the light theme again,
its collapsed icon rail scrolls with the footer pinned at the bottom, and a
line divides the footer from the navigation.

### Fixed

- App shell: the current page's sidebar item is highlighted again in the light
  theme, and rows show a hover fill there. Both used `--accent`, which is the
  light sidebar's own fill (`oklch(0.97 0 0)`), so they didn't show. They now
  use a new `--shell-sidebar-accent` token, a step darker than the sidebar
  (`--accent` in dark, as before). Brand themes can override it.
- App shell: the collapsed sidebar (the icon rail) scrolls when its items don't
  fit, and its footer (footer items, the collapse row, the account menu) stays
  pinned at the bottom. Before, the rail turned scrolling off so its tooltips
  could reach past it, which pushed the footer off the bottom of the window.
  The rail's tooltips are now positioned against the window, so they still
  show in full beside a scrolled rail. Collapsing or expanding keeps the
  current item in view.

### Changed

- App shell: a 1px line (the border colour) separates the sidebar's footer
  from the navigation, expanded and collapsed.

## [0.36.0] - 2026-11-12

Sign in with Microsoft is neutral in every brand, and the app's icon takes a
brand colour of its own. The button is black in light and white in dark, as
Microsoft's are, and `--app-icon` lets a brand colour the app shell's sidebar
tile and the mark over the sign-in form while the app keeps the neutral theme.

### Changed

- Sign in with Microsoft on `<.sign_in_page>` is neutral in every brand: black
  with white text in light, white with black text in dark (the theme's text and
  page colours), as Microsoft's own buttons are. A brand's primary no longer
  colours it.

### Added

- `--app-icon` and `--app-icon-foreground`: the app's icon (`<.app_shell>`'s
  sidebar tile and the mark over the sign-in form) takes them when a brand sets
  them, else the theme's primary as before. A brand can put its icon in the
  brand colour while the app keeps the neutral theme.

## [0.35.1] - 2026-11-12

A fix for the sign-in page: an app's own notice written self-closing no longer
crashes it.

### Fixed

- A self-closing `<:alert title="…" />` on `<.sign_in_page>` (a title with no
  description) no longer crashes the page.

## [0.35.0] - 2026-11-12

The sign-in page takes its colours from the theme. A brand theme's
`--sign-in-accent` runs through the application's name over the picture, and
a brand theme can scope itself (`data-brand="acme"`) to brand just the
sign-in page in an app that keeps the neutral theme.

### Added

- The sign-in page takes its colours from the theme: a brand theme's
  `--sign-in-accent` runs through the application's name over the picture
  (tinted towards it at the ends), as its primary already colours the button
  and the mark. Unset, the name stays neutral. A brand theme can give itself a
  scope (`[data-brand="acme"]`) to brand just the sign-in page in an app that
  runs the neutral theme: `<.sign_in_page data-brand="acme">`. The theming
  rules say which tokens such a scope restates.

## [0.34.0] - 2026-11-12

A sign-in page for every app that signs people in with Microsoft:
`<.sign_in_page>` takes the app's name, picture and routes and gives the same
page at every size. Phones get the form edge to edge, tablets a card, and
desktops a panel naming the application beside the form. The page words what
happened last (signed out, no access, access ended, Microsoft unavailable)
from a flash key, so every app says it the same way, and holds the
development sign-in for development and test builds.

### Added

- `<.sign_in_page>`: one sign-in page for every app that signs people in with
  Microsoft, so apps' sign-in pages match at every size. Phones get the form edge
  to edge with a 44px button, tablets a card, and desktops a panel naming the
  application (the org, the name large, a rule and the tagline) beside the form.
  `image` puts the app's picture behind the panel and the tablet card,
  `--sign-in-title-fill` colours the application's name, and `<:panel>` replaces
  the panel's centre. What happened last shows above the button, worded by the
  page from a flash key (`put_flash(conn, :sign_in, "no_access")`): `signed_out`,
  `unavailable`, `canceled`, `failed`, `no_access`, `ended` and `not_configured`,
  red for a refusal or a failure. `configured={false}` disables the button.
  `<:development>` holds the development sign-in, for development and test
  builds; its labelled sections fold away, and the browser remembers what's
  hidden. `ShadcnDaisyui.Components.SignIn.notice/2` gives a notice's wording.
  The docs site's Sign-in page guide shows it at each size and in every state.

## [0.33.0] - 2026-11-06

The installer now wires up the reload toast after a deploy: `mix
shadcn_daisyui.install` and `mix shadcn_daisyui.upgrade` add `on_mount
ShadcnDaisyui.NewVersion` to the app's `live_view` macro, so every LiveView
offers a reload when its assets are out of date, and they say so when the root
layout's CSS or JS has no `phx-track-static`. Run `mix shadcn_daisyui.upgrade`
in an app installed earlier.

### Added

- `mix shadcn_daisyui.install` and `mix shadcn_daisyui.upgrade` wire up
  `ShadcnDaisyui.NewVersion`: they add `on_mount ShadcnDaisyui.NewVersion` to the
  `live_view` macro in `lib/<app>_web.ex`, right after `use Phoenix.LiveView`, so
  every LiveView, in a live session or not, offers a reload after a deploy. An app
  whose web module or router already has the hook is left alone, a second run
  changes nothing, and when there's no `use Phoenix.LiveView` to add it after, the
  task prints the line to add by hand. Both tasks also check that the root
  layout's own stylesheet and script keep `phx-track-static` (the hook compares
  them against the cache manifest) and print the tags to add when they don't.
  Run `mix shadcn_daisyui.upgrade` in an app installed earlier.

### Security

- The package's and the docs site's locked dependencies move past their security
  advisories (phoenix 1.8.9, phoenix_html 4.4.0, phoenix_live_view 1.2.9, plug
  1.19.5, plug_crypto 2.2.1; the docs site also bandit 1.14.1 and lazy_html
  0.1.13). Lock files only: no requirement changed, and your app resolves its
  own versions.

## [0.32.0] - 2026-11-06

After a deploy, a page opened earlier now says so: `ShadcnDaisyui.NewVersion`, an
`on_mount` hook for every live session, shows one sticky "A new version is
available" toast with a Reload button when the page's tracked assets are out of
date. It never reloads by itself. Toast buttons take `reload: true` to reload the
page in the browser, from LiveView or JS.

### Added

- `ShadcnDaisyui.NewVersion`, an `on_mount` hook for every live session
  (`on_mount: [MyAppWeb.Auth, ShadcnDaisyui.NewVersion]`). After a deploy, a page
  opened earlier keeps its old stylesheet and script, and looks broken once
  LiveView sends it the new markup. When a root LiveView connects and
  `Phoenix.LiveView.static_changed?/1` says its `phx-track-static` assets aren't
  the latest, the hook shows a sticky toast, "A new version is available - Reload
  the page to get it.", with a Reload button and a close button. Every page
  mounted before the reload updates the same toast (`id: "new-version"`). It never
  reloads by itself, since someone may be partway through a form. `title:`,
  `description:` and `action:` word it (`{ShadcnDaisyui.NewVersion, title: "…"}`).
  Dead renders and child LiveViews are skipped. In development there's no cache
  manifest, so no toast shows; the module docs say how to try it locally.
- Toast buttons that reload the page: `push_toast(socket, msg, action: %{label:
  "Reload", reload: true})` (and `cancel:`), and `toast(msg, { action: { label:
  "Reload", reload: true } })` from JS. The browser calls
  `window.location.reload()` itself, with no round trip, so it works while the
  socket is down. A button takes `event` or `reload`, not both (`push_toast/3`
  raises).
- The docs site's Sonner page has an "After a deploy" example with a Reload
  action.

## [0.31.4] - 2026-11-05

A chip that a patch removes and renders again before its exit ends - the same value
back, as when a filter changes in two quick patches - now cancels its exit and stays,
instead of disappearing until the page reloads.

### Fixed

- `<.chip_row>`: a chip removed and rendered again before its 150ms exit ended (the
  same value back, e.g. a filter changed in two quick patches) no longer disappears
  until the page reloads. LiveView removes a `phx-remove` element once its
  transition ends, even when a later patch rendered it again, and the hook had
  hidden it. A chip that comes back now cancels its exit from where it stands,
  keeps its node and stays, in the row, in the "+N" popover, and as a stacked
  chip's value. Removed again later, it goes as usual.

## [0.31.3] - 2026-11-03

A chip row's "+N" panel and a tab nav's More menu now open in the browser's top
layer, so nothing clips them: a chip row in a `<.data_table>` cell shows its whole
panel over the table, follows "+N" as the table scrolls and closes once "+N" is out
of view. A click in the panel never opens the row behind it.

### Fixed

- `<.chip_row>`: the "+N" panel opens in the browser's top layer
  (`popover="manual"`), so an ancestor that clips no longer cuts it off. In a
  `<.data_table>` cell (cells clip, the body scrolls) only a sliver of it showed;
  now the whole panel shows over the table. It is placed from where "+N" is on
  screen: under it, start-aligned, end-aligned near the window's right edge, shifted
  in on a phone, and above "+N" when the window has more room there. It follows "+N"
  while the page or any scroll region scrolls and when the window resizes, and closes
  once "+N" scrolls out of view or under a sticky header (focus in the panel goes
  back to "+N"). It stays in the row in the DOM, so a click outside, Esc, the
  keyboard, removing a chip from it and LiveView patches work as before.
- `<.data_table>`: a click in a popover inside a row (a chip row's "+N" panel) no
  longer opens the row (`dt:open`). Pressing on the panel's padding or a chip's
  label focuses the panel (`tabindex="-1"`), not the row, so the panel no longer
  closes before the click lands and opens the row behind it.
- `<.tab_nav>`: the More menu opens in the top layer the same way, so a card or a
  scroll region around the row no longer clips it.

### Changed

- The +N panel and the More menu render `popover="manual" tabindex="-1"`. Plain-HTML
  markup without them keeps working: the panel opens inside the row, as before.

## [0.31.2] - 2026-11-02

A toast's stored height now follows its width, so hovering a stack after the window
was widened or rotated no longer sets a toast to its old height. Only error flashes
show a close button now, since info flashes clear themselves.

### Changed

- `<.flash>`: only error flashes show a close button. Info flashes clear themselves
  after their duration, so they no longer have one, unless the toaster has
  `close_button`. Errors never time out and keep theirs.

### Fixed

- Toasts: a toast's stored height now follows its width. It was measured only when
  the toast was created or updated, so after the window was widened or rotated,
  hovering the stack set the toast to its old height (a flash shown in a 40px wide
  window grew from 54px to 639px). Toasts are now re-measured and the stack laid out
  again whenever a toast's width changes.

## [0.31.1] - 2026-10-30

A number card's trend now runs edge to edge when its data starts late or stops
early, instead of ending in a vertical cliff.

### Fixed

- `<.number_card>`: a trend's `nil` points at either end are dropped before the
  chart is built, so the line and its fill run edge to edge instead of stopping in
  a vertical cliff while the x axis carries on. `nil`s in the middle are still
  bridged, and with fewer than two points left the card draws no trend.

## [0.31.0] - 2026-10-30

A filter with several values is now one stacked chip whose values open inline in
the row, each with its own ×, and chips read clearly against the page in light
mode through their own `--chip-background` token. `State.chips/3` changes its output
for those filters, so check your `dt:unfilter` handler when upgrading (see Changed).

### Changed

- **Breaking: `State.chips/3` returns `{key, [{value, label}, ...]}` for a filter
  with two or more values** (`{key, label}` for one, as before; it used to be
  `{key, "A or B"}`). Two things to check when upgrading:
  - An app whose `dt:unfilter` handler ignores `"value"` clears the whole filter
    when someone clicks one value's ×. Add this clause before the existing one:

    ```elixir
    def handle_event("dt:unfilter", %{"key" => key, "value" => value}, socket) do
      state = State.remove_value(socket.assigns.state, key, value, @opts)
      {:noreply, push_patch(socket, to: ~p"/orders?#{State.to_params(state, @opts)}")}
    end
    ```

  - Code that treats the second element as text (`"Status: " <> label`) raises on
    the list. Leave list chips as they are; the stack is named after the
    `:filter`'s `label`.
- **A chip's fill has its own token, `--chip-background`**: `oklch(0.922 0 0)` in
  light (about 1.26:1 on white; `--secondary` was about 1.09:1, so chips nearly
  disappeared) and `--secondary` in dark. It applies to the `secondary` chip variant
  only: `--secondary` and `badge-secondary` don't change, and "+N" stays outlined.
  Brand themes can override it.

### Added

- **Stacked filter chips in `<.chip_row>` and `<.table_toolbar>`.** A filter with
  several values no longer shows as one long chip whose × clears everything: it is
  one stacked chip, the first value's name and a count ("Acme sandbox +2") with
  card edges behind it. Its values slide out of the stack and open inline in the
  row, each with its own ×, while the chips after it slide over to make room: on
  hover (under `@media (hover: hover)`, after a short pause), keyboard focus or a
  tap. One stack is open at a time and the stack's face and × never move. The row
  stays on one line: chips after the stack fold into "+N" when there is no room,
  then the last values do, and "+N" opens by itself when no value fits (a phone).
  A closed stack counts as one chip when the row fits, and
  its values show flat in "+N".
  - `<.chip_row>`: `<:chip items={[%{value, label, on_remove}]}>`. Two or more make
    a stack, and the inner block names the filter for screen readers; one is a normal
    chip. The chip's `on_remove` clears the filter; `removable={false}` hides only
    that ×, and an item's `removable: false` hides its own.
  - `<.table_toolbar chips>`: also `{key, [{value, label}, ...]}` and
    `{key, [{value, label}, ...], :fixed}`. A value's × sends `dt:unfilter` with
    `%{"key" => key, "value" => value}`; the stack's × sends `%{"key" => key}`.
  - `State.remove_value/3,4` takes one value off a filter, and goes back to the
    filter's default when none are left.

### Fixed

- The "+N" popover shifts back into the window when it is too wide for either
  alignment (a phone) instead of running off the edge.

## [0.30.0] - 2026-10-29

A progress row can give each part's count in its legend without numbers on
the bar: `segmentLabels: "legend"`.

### Added

- **`options.plugins.segmentLabels: "legend"`** gives a one-row stacked bar
  (a progress row) each part's count in its legend ("Completed 61") without
  drawing numbers inside the parts - for a slim row, or a bar that should
  stay bare. The legend's numbers follow the value axis's `ticks.format` and
  new data, as with `true`; with several rows the legend keeps the names.
  `segmentLabels: true` is unchanged: numbers on the parts and in the legend.

## [0.29.0] - 2026-10-29

A stacked bar can carry each part's number on the part itself, shown only
where it fits, while a progress row's legend gives every part's number. That
legend also no longer loses lines on a phone.

### Added

- **`options.plugins.segmentLabels: true`** puts each part of a stacked bar
  chart's value on the part itself: centred, in the chart's 12px text, as its
  tooltip writes it (the value axis's `ticks.format`). A label shows only
  where it fits - the text's width plus 8px inside the part (inside its 2px
  gap), on a bar at least 16px thick - so a part too narrow has none rather
  than spilling into its neighbour or being cut off. Labels re-fit as the
  chart resizes, takes new data or hides a series, redraw on a theme change,
  and don't animate under reduced motion. On a one-row stack (a progress
  row) the legend gives each part's number too ("Completed 61"), so every
  number stays on screen; with several rows the legend keeps the names. The
  text is foreground or the surface colour, whichever reads better on the
  part's fill as drawn (a hovered part is darker), or black or white where
  neither reaches 4.5:1 - on `chart-1` neither white nor the light
  foreground does, so its numbers are dark in both modes. The hidden table
  and the tooltips are unchanged. See "Progress row, counts on the parts" on
  the Chart page; `/lab/charts` has it on its progress row.

### Fixed

- **A progress row's legend keeps every line on a phone.** Chart.js caps a
  legend at half the canvas, and a one-row chart is a 36px row, so once the
  legend wrapped (a narrow card) only its first line showed - two of a
  four-state progress row's states were missing. Horizontal bar charts,
  which size themselves to their rows, now grow for the whole legend
  instead, and settle in one or two passes when it's taller than the
  canvas.

## [0.28.1] - 2026-10-28

A number card's trend always leaves room above its peak - a flat series is a
level line, a small wiggle a gentle one - and labels above a leaderboard's
bars no longer clip at the top of the chart.

### Fixed

- **A number card's trend always has room above its peak.** Its range came
  from Chart.js's nice ticks, so a peak on a round number (or a flat series)
  sat on the canvas's top edge and the line looked like it ran off the card,
  while other peaks had room. The range now comes from the data: the peak
  sits a sixth of the trend's height below its top, every time, and the
  range is at least a fifth of the top value, extended below the data, so a
  flat series is a level line at that height and a 1-point wiggle (36% to
  37%) a gentle line rather than a full-height V. A `scales.y` `min` / `max`
  from the server still wins.
- **Labels above the bars no longer clip at the top.** With
  `endLabels.position: "above"` (and on narrow screens) the first row's name
  and label had no room over the canvas's top edge. The kit now pads the top
  by the font size plus the 4px gap (16px), and the canvas grows by it (rows
  × row height, plus that room). A top padding the server already passes
  counts toward it - the larger wins - so an app that padded the top itself
  (`options.layout.padding.top: 12`) gets 16px, not 28; it can drop its own.

## [0.28.0] - 2026-10-28

Leaderboard labels can sit above the bars at every width, a number card's
trend now runs to the card's edges, and the change badges have borders in
their own tone, with every badge's text at 4.5:1 or more in light and dark.

### Added

- **`options.plugins.endLabels.position: "above"`** puts a horizontal bar
  chart's names and end labels above the bars at every width, so the bars run
  the card's full width (side by side while they fit, on two lines when they
  don't). The default, `"auto"`, is unchanged: at the bar ends, moving above
  only on a narrow screen.

### Fixed

- **A number card's trend runs edge to edge.** Chart.js's auto padding (room
  for a hover point and half the line) left a 1px strip inside the card's
  border at both sides and the foot; a `variant="trend"` chart now draws to
  the edges, keeping half the line above a peak. The number card's trend
  config no longer sets `layout` (a padding there would replace the hook's).
- **Stronger borders on the change badges.** The period's badge ("vs PP") is
  edged in foreground at 18% over the card instead of `--border-color`, which
  nearly vanished on a card; the good, bad and neutral badges are edged in
  their own tone at 30% over the card.
- **The neutral change badge's text reaches 4.5:1** in light (it was 4.35:1,
  muted-foreground on muted): a tenth of foreground is mixed in. Text contrast
  is now 4.74 / 5.47 / 5.69 / 5.19 (vs, good, bad, neutral) in light and
  6.94 / 7.92 / 6.43 / 6.44 in dark.

## [0.27.0] - 2026-10-28

The number card explains itself and compares: a ? beside the label says what
the number counts, badges set it against another period (good news green, bad
news red), and the whole card can open what's behind the number. Its trend now
shows its peaks and has no gaps.

### Added

- **`<.number_card>` help, changes and links.**
  - `help`: a ? after the label that shows what the number counts, in a
    popover on hover, focus or tap (a 44px target on touch). The button is
    described by the text.
  - `<:change vs by percent direction good>`: badges comparing the number with
    another period, under the line and floating over the trend: an outline
    badge naming the period ("vs PP"), then the difference and the change with
    an arrow. Good news (`direction` matching `good`, default `"up"`) is tinted
    green, bad news red, flat or `good="none"` neutral. Several `<:change>`s
    sit side by side (vs PP, vs PY).
  - `navigate` / `patch` / `href`: the whole card is a link, for opening what's
    behind the number. The label is the link, stretched over the card; the help
    stays its own button. Hover tints the card, keyboard focus rings it.

### Changed

- **A number card's trend shows its peaks:** it no longer fades out toward the
  top, so a spike is as clear as the rest of the line.
- **A trend bridges missing points:** a `nil` (a day with nothing to count) no
  longer leaves a gap in the line (`spanGaps`).
- The number card no longer clips (`overflow: hidden`) or isolates its
  content: the trend clips itself, so the help can float over the card's edge
  and the cards beside it.

## [0.26.0] - 2026-10-28

A chart kit, as an optional part: `<.chart>` draws any Chart.js chart from an
ordinary config the server sends, `<.number_card>` is a dashboard's headline
figure, and both take their look from the theme. Apps that don't use charts
load nothing new.

### Added

- **`<.chart>`** (`ShadcnDaisyui.Components.Chart`, imported by
  `use ShadcnDaisyui.Components`): `id`, `label`, `config` - a Chart.js config
  (`type`, `data`, `options`) as Elixir maps, any stock chart type. One hook
  draws every chart (`ShadcnChart`), and when LiveView changes `config` it
  moves the same chart to the new data. The look is set once, from the
  tokens: series take `--chart-1…5` in order, text `--foreground` /
  `--muted-foreground`, grid lines `--border-color`, the gaps between stacked
  parts the surface behind the chart, the font the page's; the tooltip is a
  popover-styled element in the top layer. Charts redraw when the theme
  changes (`setTheme`, any `data-theme` change, the OS scheme), brand themes
  and theme islands included.
  - Bars are at most 24px with a 4px rounded data end, square at the baseline;
    stacked parts are parted by a 2px surface gap; a single stacked bar with
    no value axis (a progress row) rounds at both ends; lines are 2px with
    their points shown on hover; one series has no legend, two or more get
    one under the chart (keys mirror the marks).
  - Kit keys Chart.js ignores: a dataset's `color` (a token: `"chart-3"`,
    `"muted-foreground"`, `"chart-1/35"` for 35% opacity, or a list per bar),
    its `key`, `data.keys`, and `options.plugins.endLabels.labels` - a text at
    each bar's end, drawn by a small Chart.js plugin; on a narrow screen it
    moves above the bars (beside the name, or under it on two lines).
  - Horizontal bar charts size themselves to their rows; tick labels on the
    value axis compact from 1,000 (`$25K`) while tooltips keep the full value
    (both follow the axis's `ticks.format`).
  - `on_click="event"` pushes `%{"id", "key", "series", "index"}` (`target`
    for a LiveComponent); dead views get a bubbling `chart:click` event.
  - Accessibility: `label` names the chart and captions a visually hidden
    table of its numbers (`format` writes them); the canvas takes focus, the
    arrow keys move the tooltip between labels (or a bar's parts) and a polite
    live region reads it, Enter / Space send `on_click`, Esc hides it. Reduced
    motion turns animation off.
- **`<.number_card>`**: a label, a big number, the line under it (the inner
  block) and a faint trend behind the number (`trend`, a filled line with its
  axes, grid, legend and points hidden; `color` picks its token).
- **The `shadcn_daisyui/charts` entry** (`priv/static/shadcn-daisyui-charts.js`):
  `import { ChartHooks } from "shadcn_daisyui/charts"` and
  `hooks: { ...Hooks, ...ChartHooks }`, or `initCharts()` in a dead view.
  `package.json` gains an `exports` map for it (`"."` stays
  `shadcn-daisyui.js`, which loads no outside code; `./priv/static/*` keeps
  working).
- **Chart.js 4.6.1 ships inside the package** (`priv/static/vendor/`, with its
  one dependency, @kurkle/color 0.3.4): apps load it from their own server,
  under a strict `script-src`, with no CDN and no npm.
  `priv/static/vendor/README.md` records the versions, the npm integrity
  hashes and the one change (the bare `@kurkle/color` import points at the
  vendored copy); `scripts/vendor_chartjs.sh VERSION` re-vendors.
- `usage-rules/styles-charts.md`: the form for each job, the series colours,
  marks, labels and the numbers in text (synced to the Swift package's
  guidelines). `usage-rules.md` gains the chart rules, a Charts section and
  the two components.
- Docs: the Chart and Number Card pages (live, light and dark), Styles →
  Charts, an optional Charts step in Installation, and `/lab/charts` (clicks
  reaching the server and a LiveComponent, data moving in place).

### Changed

- **The `--chart-1…5` tokens have new values.** The old ones failed the
  categorical palette checks: in light, chart-3 was too dark and grey
  (L 0.40, C 0.07) and chart-4 / chart-5 (yellow, amber) were too alike to
  tell apart, with or without colour blindness (ΔE 5.6 / 7.4); in dark,
  chart-2 and chart-3 were too light for the band; and slot 1 was orange in
  light but blue in dark, so a series changed colour with the theme. Now
  the same five hues in both modes, in a fixed order (blue, orange, aqua,
  yellow, magenta), stepped for each card surface, passing the lightness
  band, chroma floor, colour-blind separation of neighbours (worst ΔE 9.1
  light, 8.4 dark) and normal-vision separation (19.6 / 19.3). Anything
  painted with `var(--chart-N)` changes colour; brand themes that set their
  own `--chart-*` keep them.
- The Chart docs page's hand-drawn bars and SVG line are gone; the
  `.chart-bar` class stays (deprecated) for markup that used it.

## [0.25.0] - 2026-10-28

The toast is now a port of svelte-sonner, set up the way shadcn-svelte ships
it: same markup, timings and stylesheet, so `toast()`, `push_toast/3` and
flashes look and move like shadcn's Sonner, and every sonner option is there.
Nothing to change in your layout, `push_toast/3` calls or flashes; two small
JS behaviours now follow sonner (see Breaking).

### Breaking

- **Updating a toast keeps what you don't pass** (sonner merges): reusing an
  `id` changes the title, type and the options you give, and keeps the rest.
  Clear one with `description: undefined` in JS, or `description: ""` from
  `push_toast/3`.
- **Action and cancel buttons close the toast without calling `onDismiss`**
  (as in sonner); the close button, a swipe and `toast.dismiss()` still call
  it. Flashes are unaffected.

### Changed

- **Toasts look like shadcn's Sonner.** 8px corners (`--radius-md`) instead
  of 10px; the description in sonner's near-foreground grey (`#3f3f3f`, 91% in
  dark) instead of the muted foreground; the action button inverts the toast's
  colours (popover foreground on popover) with a 4px radius instead of using
  `--primary`; the cancel button is sonner's translucent text colour; the
  close button sits at the top start corner on every position (it moved to
  the right on right-hand stacks); `rich_colors` uses sonner's own light and
  dark palettes instead of tints of the status colours (override
  `--success-bg` … `--error-text` on `[data-sonner-toaster]` for a brand).
- **Toasts move like sonner's.** Unmounted 200ms into the exit; a dismissed
  toast keeps its place in the stack until it's gone; swipes lock to one
  axis, dismiss only toward the stack's edges (down or right for
  bottom-right) and stretch, dampened, the other way, then fly out the way
  they were thrown; promise toasts fade the spinner out as the result icon
  scales in; pressing a toast pauses the timers; the newest toast comes first
  in the tab order; Esc returns focus to where Alt+T took it from.

### Added

- `<.toaster>`: `invert`, `theme` (`auto` follows the page, or
  `light | dark | system`), `gap`, `offset` / `mobile_offset` (px, a length, or
  per side), `hotkey`, `dir`, `swipe_directions`, `toast_options` (classes per
  part and type, `unstyled`, styles, default `duration` / `close_button`),
  `container_aria_label`, `close_button_aria_label`, `toaster_id` for a second
  toaster, `pause_when_page_is_hidden`, `duration={:infinity}`, `class` on
  each toast list, and `<:success_icon>` … `<:close_icon>` slots for your own
  icons (an empty slot hides one).
- JS: `toast.custom((id) => element)` (headless), `toast.getActiveToasts()`,
  per-toast `invert`, `richColors`, `unstyled`, `class`, `classes`,
  `descriptionClass`, `style`, `actionButtonStyle`, `cancelButtonStyle`,
  `dismissible`, `testId`, `toasterId`, `icon: null`; `toast.promise` takes a
  fetch `Response` that isn't ok as an error, an optional `loading`, and
  `success` / `error` functions returning `{ message, ...options }`.
- `push_toast/3`: `:rich_colors`, `:invert`, `:dismissible`, `:icon` (a
  heroicon class, or `false`), `:class`, `:description_class`, `:classes`,
  `:unstyled`, `:toaster_id`, `:test_id`, and `duration: :infinity`.

## [0.24.3] - 2026-10-26

One behaviour fix, no markup changes: the `<.app_shell>` sidebar keeps its
scroll position from page to page, and shows the new page's item if it's out
of view. It comes with `shadcn-daisyui.js`; apps need no changes.

### Fixed

- **The `<.app_shell>` sidebar lost its scroll position on every page
  change.** A LiveView navigation (`<.link navigate>`, `push_navigate`,
  back/forward) replaces the whole shell, so the sidebar's navigation started
  at the top again: someone who scrolled down to a group near the bottom lost
  their place with each click. The navigation now keeps its position from
  page to page, in the expanded sidebar and after the rail expands again
  (Cmd/Ctrl+B, `shadcn:toggle-sidebar`). It's back before the new page
  paints, instantly (no smooth scroll), and if the new page's active item is
  out of view it scrolls just enough to show it. A full page load in the same
  tab (a dead view, a reload, a link to another `live_session`) keeps it too,
  through sessionStorage (`shadcn:sidebar-scroll`). It ships in
  `shadcn-daisyui.js`: no markup or app changes. Phones are unchanged.

## [0.24.2] - 2026-10-26

One layout fix, no markup changes: a `<.table_card>`'s rows are one height
whether or not they hold a ⋯ menu, a small button or a badge, and the
`<:empty>` row matches them, so a card with no rows lines up with a card
beside it that has some.

### Fixed

- **`<.table_card>` rows weren't one height.** A row with a ⋯
  `<.dropdown_menu>` was 60px against a row of text's 45px (the trigger's
  36px box set the line), a row with a badge 48px, and the `<:empty>` row 69px
  (its own 24px padding), so a card with no rows didn't line up with a card
  beside it that had one. The empty row now has a row's padding and line, and
  where a row's cells sit side by side (`grid`, or stacked from 40rem) a small
  control in a cell - a button up to the default size, the ⋯ menu's trigger,
  a badge - sits in the row's padding: centred, at its full size, its focus
  ring clear of the row lines. On touch screens each button's hit area is
  44px and still fits in the row, so rows keep one height there too. Taller
  content (two lines, an avatar) still makes its row taller. No markup
  change.

## [0.24.1] - 2026-10-26

Two layout fixes, no markup changes: a dialog that sits straight inside an
`<.app_shell>` page opens over the whole window at its own size, and
`<.table_card>` no longer cuts off the menus and pickers inside it. Apps
that wrapped their dialogs in a `contents` div can drop the wrapper.

### Fixed

- **A dialog straight inside an `<.app_shell>` page took the page's reading
  width.** The rule that keeps a non-`wide` page's children to 48rem reached a
  `<dialog>` that was a direct child of the page, so an open sheet was 48rem
  wide instead of its own width, and a modal whose own width didn't win was
  48rem wide from the window's left edge, its box off-centre and its backdrop
  over that strip only. The rule now leaves out every `<dialog>` (dialog,
  alert dialog, sheet, drawer, command) and any `[popover]`: they open over
  the whole window wherever they sit in the page, as outside the shell, with
  no `contents` wrapper. Closed, they still add no gap.
- **`<.table_card>` clipped the menus inside it.** The card was
  `overflow: hidden`, so a row's ⋯ `<.dropdown_menu>` (and a popover or a
  select, combobox or date panel, in a row or in `<:actions>`) was cut off at
  its edge - the menu on the last or only row almost entirely. The card no
  longer clips; the rows at its corners round with it instead, so row lines
  and a `row_class` background still stay inside the rounded corners. The
  usage rules now say row actions are a ⋯ `<.dropdown_menu align="end">` in
  the last column, and that `<.table>`, the static table recipe and
  `<.data_table>` do clip (they scroll, or round their corners that way), so
  a ⋯ menu per row belongs in a table card.

## [0.24.0] - 2026-10-24

Confirmations, code and AI chat: `<.alert_dialog>` and styled `data-confirm`,
`<.code_block>`, and the chat kit - `<.message_scroller>`, `<.trace>` and
`<.prompt_input>` (in `ShadcnDaisyui.Components.Conversation`). All new and
opt-in; existing markup renders as before apart from the fix below.

### Added

- **`<.alert_dialog>`** (in `ShadcnDaisyui.Components.Overlay`, imported by
  `use ShadcnDaisyui.Components`): shadcn's AlertDialog on a native modal
  `<dialog role="alertdialog">`, `aria-labelledby` its `<:title>` (required,
  the question) and `aria-describedby` its `<:description>`. Cancel comes
  first and takes focus when it opens (`cancel="Keep editing"` relabels it);
  `<:action variant="default|destructive">` (required) is a button, or a link
  when it has `navigate` / `patch` / `href` (+ `method`), and passes every
  other attribute through - `phx-click` (+ `phx-value-*`), `type="submit"` +
  `form`, `id`, `disabled`. Choosing it closes the dialog; `close={false}`
  leaves that to the server (`push_hide_modal/2`). Esc cancels, a backdrop
  click doesn't close it (on an app shell page too), and the browser returns
  focus to whatever opened it. Opens like the other modals: `<:trigger>`,
  `show_modal/2`, `push_show_modal/2`, or `show` + `on_close` (Cancel, Esc and
  the action each run `on_close`). `size="sm"` (20rem, centred, the buttons
  side by side) and `<:media>` (a 64px muted square above the title, left of
  it from `sm`) as in shadcn. Theme classes: `.alert-dialog`,
  `.alert-dialog-sm`, `.alert-dialog-header`, `.alert-dialog-media`,
  `.alert-dialog-title`, `.alert-dialog-description`, `.alert-dialog-footer`
  (phones: centred header, the action above Cancel, both full width; from
  640px left-aligned with the buttons in a row on the right). With reduced
  motion it fades without the zoom. No inline handlers: Cancel and the action
  close it through one delegated listener in `shadcn-daisyui.js`.
- **Styled confirmations (opt-in)**: `initConfirmDialog()` (exported from
  `shadcn-daisyui.js`; call it once in `app.js`, or pass
  `initShadcnDaisyui({ confirm: true })` in a dead view) replaces the
  browser's `confirm()` for every `data-confirm` - dropdown and command
  items' `confirm`, `<.link data-confirm>`, any button - with the package's
  alert dialog. The click is stopped in the capture phase before
  `phoenix_html` or LiveView see it; Cancel or Esc does nothing, and the
  action replays the click on the same element (its `data-confirm` lifted for
  that one click), so `phx-click`, `data-method` links, plain links and form
  submits run exactly as before. A command palette item still closes its
  palette only once accepted. Per element: `data-confirm-description`,
  `data-confirm-action` (the action's label, default "Continue"),
  `data-confirm-cancel`, `data-confirm-variant` (a destructive dropdown item
  or `btn-error` button gets a destructive action by default);
  `initConfirmDialog({ action, cancel })` sets the default labels.
  `confirmDialog(message, options)` asks the same way from your own code and
  returns a promise of the answer. Works under a strict `script-src` policy.
- **`<.code_block>`** (`ShadcnDaisyui.Components.CodeBlock`, imported by `use
  ShadcnDaisyui.Components`): shadcn/ui's Code Block, for webhook and API
  payloads, integration logs, import error reports, before/after diffs in a
  record's history and code in chat replies. Rendered on the server with no
  syntax highlighting (shadcn's Shiki is a heavy client dependency): `code`
  is split into lines and HTML-escaped; `lines` gives each line a variant -
  strings, `{:added | :removed | :highlighted, text}`, or `Phoenix.HTML.raw/1`
  lines an app highlighted itself (e.g. Makeup, one fragment per line). Added
  and removed lines get a `+` / `−` marker and a tint (muted, destructive/10),
  never colour alone; `highlight={[42, 50..52]}` tints lines by number.
  `line_numbers` (from `start_line`, the gutter widening to the widest
  number), `wrap`, and `content_class="max-h-72"` to cap the height: the
  scroll region's edges fade while there is more to scroll to (scroll-driven,
  so no overflow means no fade). An optional header holds `title` (a filename
  or label, truncating) with an `icon` and the actions - `<:actions>` buttons
  (the `code-block-action` class: shadcn's 24px ghost icon button, 44px hit
  area on touch) and Copy; without a title the actions float at the top end,
  showing on hover or focus (always on touch screens). `<:footer>` for a Show
  more or Download row. `variant="destructive"` for error output, `size="sm"`
  (text-xs, 12px padding) inside a card, sheet or chat reply. The scroll
  region is a `<pre role="region" tabindex="0" dir="ltr">` named by the title
  (or `label`, default "Code"); its keyboard focus rings the whole block.
  Line numbers and diff markers are CSS generated content, so a selection
  never picks them up; the numbers are silent to screen readers and the
  markers read "Added" / "Removed" (`--code-block-added-label` /
  `--code-block-removed-label` translate them). Copy copies every line's
  plain text (no numbers or markers, highlighting stripped, blank lines kept)
  or `copy_text`, through `navigator.clipboard` with an `execCommand` fallback
  (insecure contexts, iframes that refuse clipboard access), then swaps to a
  check for 2s while a polite live region says "Copied" (`copy_label` /
  `copied_label`) and dispatches `code-block:copied`; `copy={false}` drops it.
  Hook: `ShadcnCodeBlock` (or `initShadcnDaisyui()` in a dead view). A gallery
  page (`/docs/components/code-block`, under Data display) shows a payload,
  line numbers, a diff, a wrapped log, error output and a small block in a
  card, with SwiftUI guidance (monospaced `Text` in a `ScrollView`,
  `.textSelection(.enabled)`, a copy button).
- **Docs**: the Alert Dialog page is now the component (default, destructive,
  small with media, opened from the server, styled `data-confirm`), rendered
  from `<.alert_dialog>` in place of the class recipe. The docs site and the
  `/lab/csp` LiveView turn on `initConfirmDialog()`, so every `data-confirm`
  there (the command palette's "Add back", dropdown items) asks in the alert
  dialog; `/docs/dark-mode` and `/lab/csp` carry an alert dialog. Usage rules:
  a confirmation is `<.alert_dialog>` (or `data-confirm` with
  `initConfirmDialog()` on), never a plain dialog or the browser's
  `confirm()`.
- **`<.message_scroller>`**: shadcn/ui's Message Scroller. A viewport that
  fills its parent (a labelled `role="region"`, a tab stop for keyboard
  scrolling), the rows in a `role="log"` live region (`aria-relevant=
  "additions"`, `aria-busy` while `busy`), and a scroll-to-latest button
  (`button="end|start|both|none"`) that is inert and out of the tab order
  while there is nothing that way. `items` is a list (keyed by `item.id`, or
  `item_id`) or a LiveView stream (`phx-update="stream"`, keyed by its DOM
  ids); the inner block renders a row (`:let`); `anchor` marks turn anchors;
  `<:above>` / `<:below>` rows sit inside the log (load earlier, a typing
  marker). Hook `ShadcnMessageScroller` (or `initShadcnDaisyui()`): opens at
  `default_position` - `"end"`, `"start"` or `"last-anchor"` (the last
  anchored turn at the top; the end when it fits) - hidden until positioned
  (shown after 2s regardless, if no script runs), and waits for a size (a
  scroller in a sheet that opens later); follows growing content (a streaming
  reply) only while the reader is at the live edge (`follow`), released by a
  wheel, touch, scroll keys or the scrollbar and picked up again at the end or
  by the button; a new anchored turn moves near the top with `peek` px (64) of
  the row above still showing, with room made under it for the reply; rows
  added above (a stream insert `at: 0`) keep the row being read in place, on
  every browser (native scroll anchoring is off); a reset stream reopens it.
  `data-scrollable` and `data-autoscrolling` for styling; the bottom edge
  fades while there is more below; `shadcn:scroll-to` (`detail: %{to: "end" |
  "start" | dom_id}`) jumps. Smooth jumps are instant with reduced motion.
- **`<.trace>` / `<.trace_line>`**: shadcn/ui's Trace, for an assistant's
  steps, tool calls, sources and plans. `<:line status icon description href
  navigate patch target>` rows: done (no status), `running` (the title
  shimmers and the glyph pulses, as a working sparkle; neither with reduced
  motion), `pending` (60%) or `error` (destructive); text-sm muted, 16px
  icons, rows 8px apart; the title is one truncated line, the description
  (70% muted, tabular figures) never truncates; a source line is a link (a
  new tab says so to screen readers). `<.trace_line id>` with `<:icon>`,
  `<:description>` and `<:detail>` is a disclosure: a button with
  `aria-expanded` / `aria-controls` and a chevron that opens the detail under
  it (the 180ms row reveal; closed detail is out of the tab order), indented
  with a line on its left; rows nest. One delegated listener toggles it (no
  hook), and the reader's choice survives LiveView patches.
- **`<.prompt_input>`**: the chat composer (Vercel AI Elements' PromptInput,
  on shadcn's field metrics). A form-bound field (`field`, or `name` /
  `value`) that grows with its text from 4rem to 12rem, then scrolls (CSS
  `field-sizing: content`, or the hook where it's missing); Enter sends and
  Shift+Enter adds a line, never while an input method is composing; Send is
  `aria-disabled` (50%) while there is nothing to send; the field clears once
  the message is on its way and keeps focus. `busy` makes the same button
  Stop (it pushes `on_stop`, default `"stop"`, or a JS; `target` for a
  LiveComponent) and Enter waits. `upload` adds an attach button (a label
  around the hidden `live_file_input`), makes the field the upload's drop
  target (primary border on accent while files are over it) and takes pasted
  files (LiveView's `track-uploads`); picked files are `<.attachment>` tiles
  above the text, like `<.dropzone>`'s (`on_cancel`, `error_text`).
  `<:suggestion value>` chips are `<.bubble as="button">`s that fill the field
  and send it (`send={false}` only fills it), or take your own `phx-click`;
  `<:tools>` sits beside the attach button. Toolbar buttons get a 44px hit
  area on touch screens; `enterkeyhint="send"`. Hook `ShadcnPromptInput`.
- **Usage rules: an AI chat page** section (the layout in `<.app_shell
  fill>`, the rows, trace for steps and sources, streaming a reply from
  LiveView with a stream insert per message and `start_async`, `aria-busy`
  until it's done, Stop as `cancel_async`, history and the composer), a "never
  hand-roll a chat scroller, step list or composer" rule, table rows for the
  three, and the two hooks in the list of components that need an `id`.
- **Docs**: Message Scroller (with a streaming preview), Trace (steps, tool
  calls, tool output in a `size="sm"` `<.code_block>`, sources, plan, a whole
  turn) and Prompt Input (suggestions, busy,
  attachments, disabled) pages in the Conversation group, each with specs,
  accessibility and SwiftUI guidance, and `/lab/chat` (dev server): a made-up
  assistant that answers from the lab's orders, streaming its steps and text,
  with Stop, earlier messages and attachments.

### Changed

- README: the "What's included" claim now matches shadcn-svelte's current
  catalog (66 components, all but Trace, Message Scroller and Questionnaire
  reproducible).

### Fixed

- **Lifted tabs showed a brighter line under the tabs in dark mode**: with
  `.tab-content` panels, daisyUI's `tabs-lift` draws a bottom border under each
  inactive tab on the same row as the panel's top border, and the translucent
  dark border colour doubled up there. The panel's border is now the only line.

## [0.23.0] - 2026-10-24

File uploads: the file input now looks like shadcn's, and `<.dropzone>` is a
file picker people can drop files on, with the picked files as attachment
tiles. New and opt-in; existing markup renders as before apart from the fixes
below.

### Added

- **`<.dropzone>`** (in `ShadcnDaisyui.FormComponents`, imported by `use
  ShadcnDaisyui.Components`): the drop area of Kibo UI's Dropzone and Dice UI's
  File Upload (shadcn/ui and shadcn-svelte have none), on a LiveView upload.
  `upload={@uploads.x}`: the zone is a `<label>` around the visually hidden
  `live_file_input` and the upload's `phx-drop-target`, so a click, a tap,
  Enter or Space opens the picker (no inline JS). Without slots the title
  ("Drop a file here, or choose one"; "files" when `max_entries > 1`; "Choose a
  file" on touch screens, which can't drag) and the description ("One .csv
  file, up to 1 MB." - accepted types, size limit, how many) come from the
  upload; `<:title touch="…">` and `<:description>` word your own. Each entry
  is an `<.attachment>` tile: uploading with its progress, done (an image
  previews with `live_img_preview`), or an error with the reason; `on_cancel`
  (an event or a `Phoenix.LiveView.JS`, `target` for a LiveComponent) adds a
  remove button that pushes `%{"ref" => ref}`. `<:entry :let={entry}>` renders
  your own (each file's errors then show under the zone). Upload errors (too
  many files) show under the zone as `text-sm text-error` lines in a polite live
  region; every error is tied to the input by `aria-describedby`, and
  `aria-invalid` marks a rejected file. Built-in English for `:too_large`,
  `:not_accepted`, `:too_many_files` and `:external_client_failure`;
  `error_text={fn error -> text end}` replaces it (`nil` keeps the default).
  `size="compact"` is one `h-9` row shaped like an input (44px on touch), the
  description under it; `disabled` dims it to 50% and takes no picks or drops.
  Dashed `border-border` at rest, `border-primary` on an `accent` fill while
  files are over it (150ms, none with reduced motion), the 3px ring while its
  input has keyboard focus. Hook: `ShadcnDropzone` (or `initShadcnDaisyui()`):
  `data-dragging` while files are over the zone on every LiveView version
  (LiveView's own `phx-drop-target-active`, from 1.1.1x, styles it too), a
  disabled zone refuses the drop, and a drop never makes the browser open the
  file. Theme classes: `.dropzone`, `.dropzone-area`, `.dropzone-icon`,
  `.dropzone-title`, `.dropzone-description`, `.dropzone-errors`,
  `.dropzone-entries`, ….
- **A plain form's dropzone**: `name` (with `accept` and `multiple`) instead of
  `upload`, for a non-LiveView multipart form. A drop puts the files the input
  accepts on the input (added to the chosen ones when it's `multiple`; posts
  `name[]`), fires `input` + `change`, and the zone names the chosen files; a
  form reset clears them. The server checks the size.
- **File input gallery examples** on the Input page (`<.input type="file">`,
  and `.file-input` default, ghost, sizes, disabled and error), and a Dropzone
  page (default, compact, uploading, errors, disabled, plain form, with iOS
  guidance: `.fileImporter` plus `.dropDestination`). Attachment's "don't use
  for" links to it. `/lab/dropzone` (dev server) runs it on real uploads.

### Fixed

- **`.file-input` started "Choose File" 12px in**, as a full-height grey block
  after an empty strip of field: the theme's field padding pushed daisyUI's
  flush button inward. It is now shadcn's `<Input type="file">`: the field
  keeps its 12px padding and "Choose file" is plain `text-sm font-medium`
  foreground text (`h-7`, no border, fill, noise or shadow) with 8px before the
  file name, in light and dark. The same applies to `<.input type="file">`
  (`.input[type=file]`), which showed the browser's own button. Colour variants
  keep the foreground text. The ring shows for keyboard focus only
  (`:focus-visible`), so it no longer stays lit after the picker closes.
- **`file-input-ghost` and `file-input-xs|sm|lg|xl` did nothing** (the theme's
  border and fixed `h-9` won): ghost drops the border, fill and shadow; the
  sizes are `h-6` / `h-8` / `h-10` / `h-12` with the button scaled to match.
- **Fields showed no error state**: `input-error` (which `<.input>` adds),
  `textarea-error`, `select-error`, `file-input-error` and `aria-invalid="true"`
  left the border grey. They now get shadcn's destructive border, and a
  destructive ring while focused.
- **Disabled fields were greyed out** (daisyUI's muted fill and faded text):
  `.input`, `.textarea`, `.select` and `.file-input` now keep their own colours
  at 50% opacity with a not-allowed cursor, as shadcn's do.

## [0.22.0] - 2026-10-23

The parts apps kept writing for themselves: a list page's data table and
toolbar, a state module for what the table shows, an empty state, a record
page's tabs, table cards, section nav and time field, and modals the server
opens. All new and opt-in; existing markup renders as before.

### Added

- **Opening modals from the server.** `push_show_modal(socket, id)` and
  `push_hide_modal(socket, id)` push `shadcn:show-modal` / `shadcn:hide-modal`,
  which the package JS listens for (as `push_toast/3` works); a modal opens
  each time it's pushed, even after the person closed it. `show` on
  `<.dialog>`, `<.sheet>`, `<.drawer>` and `<.command>` keeps it open while
  true: it opens on mount (a modal rendered with `:if` opens as it appears)
  and whenever `show` turns true, and closes when it turns false. `on_close`
  (an event or a `Phoenix.LiveView.JS`) runs when the person closes it - Esc,
  the backdrop, a close or Cancel button - so the assign can follow; closing
  from the server doesn't run it. Docs: a button opens from the browser, a
  decision the server makes opens from the server.
- **`<.empty>`**, shadcn's Empty: an icon (or `<:media>`) in a 40px muted
  circle, a title, one muted line and `<:actions>`. `variant="card"` (default)
  is a bordered card with 48px vertical padding; `variant="plain"` sits inside
  a table or card. Theme classes: `.empty-state`, `.empty-state-media`,
  `.empty-state-title`, `.empty-state-description`, `.empty-state-actions`.
- **`<.data_table>`**: a card that fills the space left (in `<.app_shell
  fill>`) whose body scrolls under a sticky, opaque header; `table-fixed`,
  cells truncate. `<:col label sort class align hide_below>`; the rightmost
  column shown at each width is right-aligned (header and cells) unless
  `align="left"`, never the first. Sortable headers send `dt:sort` and show
  an up or down arrow beside the label, outside its layout (before it on
  right-aligned columns; an up-down arrow on hover), with `aria-sort`. Rows
  are focusable: a click or Enter sends `dt:open` (not on links, buttons,
  inputs, labels, `[data-row-ignore]`, or a click that ends with text
  selected); Cmd/Ctrl-click and middle click open `row_href` in a new tab;
  `active_id` highlights the row last opened and scrolls it into view.
  `selectable` adds a checkbox column (from `md`): `dt:select` with `shift`
  (Shift-click ticks the range without selecting text), a header checkbox
  (`dt:select_all`) that is ticked or half-ticked from the rows after every
  update, and a bulk bar that replaces the column labels while rows are ticked
  so the rows never move: "N selected" (or "All M selected"), "Select all M
  orders" (`dt:select_matching`) when every loaded row is ticked and
  `matching` says more match, `:bulk`, Clear (`dt:clear`). `more` sends
  `dt:more` once the end comes within about 200px, once until the reply.
  `scroll_key` keeps the body's scroll position (per view) in
  `sessionStorage`; a new sort, search or filter starts it at the top. `edge`
  runs it edge to edge on phones; while rows are ticked the body leaves room
  for a floating bar on phones. `:empty` (with `title` and `icon`) and
  `:empty_action` use `<.empty>`'s in-table layout. Every event carries
  `"table" => id`; `target` sends them to a LiveComponent. Hook:
  `ShadcnDataTable` (old `[data-datatable]` docs-showcase markup still gets the
  showcase); in a dead view the table dispatches `shadcn:data-table`
  (`{event, payload}`) instead, and `dt:more` waits for the page to change
  the rows before asking again. Theme classes: `.data-table`,
  `.data-table-scroll`, `.data-table-sort`, `.data-table-bulk`, ….
- **`<.table_toolbar>`**: the one row above a data table, as a form that
  sends `dt:filter` on change and submit. `views` as a `<.tab_nav>` (patch
  links with counts, an edited view's dot, a "Views" menu of `menu` entries)
  or, without views, "N orders" ("N of M" while filtered); the search (`q`,
  debounced 200ms; it takes the row on phones without views); a Filters button
  with the number of filters on; `:more` (hidden on phones). The filters that
  are on show as a `<.chip_row>` in a `<.reveal>` (always rendered, so it
  collapses around the last chip); removing one sends `dt:unfilter`, `:fixed`
  chips can't be removed; then `:save` and "Clear all" (`dt:reset`). The
  filters sheet holds each `:filter` under its label (they apply as they
  change; the sheet stays open), on phones a "Sort by" select named `sort`
  (from `sorts`, the first the default order; "As the table is sorted" when
  the current sort isn't one of them), and "Clear all" / "Show N orders".
- **`ShadcnDaisyui.DataTable.State`**: plain Elixir for what a table shows.
  `from_params/2` / `to_params/2` (sort, search and filters in the URL, `q`,
  `sort`, `dir=desc` and one param per filter, defaults left out), `filtered?/2`,
  `values/1` (a comma list; `"any"`, `""` and nil are none), `any_of?/2`,
  `put_search/2`, `put_filters/4`, `chips/3`, `sort_value/1`, `parse_sort/3`
  (the value first), `toggle_sort/2` (ascending, descending, default), `run/3`
  (search every word, filter, sort with empty values last and dates and times
  by value), and the selection: `select/4` (Shift ticks the range from the
  anchor in the order shown), `select_all/2`, `keep_visible/2`, `clear/1`,
  `selected?/2`. Ids are kept as strings.
- **`<.record_tabs>`**: a tab row inside a record (`tabs`, `active`); a tab
  sends `"tab"` with `%{"tab" => key}` (`event` and `target` change that),
  `role="tab"` + `aria-selected`, the active tab underlined, one tab stop with
  arrow keys. Theme classes: `.record-tabs`, `.record-tab`.
- **`<.table_card>`**: a card with a title, description, `:actions` and rows
  (`:col` with `label`, `class`, `align`; `:empty`). Row lines run edge to
  edge, the last row's padding is the space under it, labels show as a header
  row from `sm`, rows stack on phones unless `grid` keeps them side by side,
  and the rightmost column is right-aligned unless `align="left"`.
- **`<.section_nav>`**: where an edit form's sections are. `variant="side"`
  (from `lg`, beside the cards it's given as its inner block, pinned just
  under the page's pinned header and level with the first card, scrolling on
  its own when taller than the window, a "Filter sections" input over 10
  sections) and `variant="select"` (below `lg`, a full-width dropdown for the
  page header's `<:below>` naming the section in view, "Group, Section" when
  grouped, 44px options with a tick). Both mark the section in view
  (`aria-current`) against the bottom of the pinned header (the last one at
  the bottom of the page); choosing one scrolls there (smoothly, or at once
  under reduced motion), keeps it marked until the scroll settles - and,
  when the page can't bring it up to the header, until the person scrolls on
  - moves focus to it and closes the select. Hook: `ShadcnSectionNav`.
- **`<.time_field>`**: a labelled `<.time_picker>` bound to a form field
  (`id`, `field`, `label`, `minute_step` 15): the label above, the picker full
  width with "Not set", and the field's errors under it once used or submitted.
- **`<.table scroll>`**: the table fills the rest of a card that grows and
  only its body scrolls, under a sticky, opaque header. Theme class:
  `.table-scroll`. Without `scroll` the markup is unchanged.
- A single `<.select>` / `<.combobox>` with a `value=""` option ("Default
  order", "Any") shows it as chosen while the value is blank, and posts `""`.
- Docs: pages for the data table (replacing the docs-only showcase), table
  toolbar, empty (replacing the hand-written recipe), record tabs, table card,
  section nav and time field, "Open from the server" on the Dialog page, a
  scrolling-body example on the Table page, usage rules for list and record
  pages, and `/lab/data-table` (a list page and its record page in a connected
  LiveView, on the dev server).

### Fixed

- Half-ticked checkboxes (`.checkbox:indeterminate`) were invisible: the dash
  drew in the primary-foreground colour on an empty box. They fill like a
  ticked box now.

### Checked

- `<.select>` keeps its chosen value across LiveView re-renders, as it has
  since 0.19.0: a pick survives re-renders that don't know about it, the
  server's echo and a stale render, and the server's own value or a reset
  wins. A browser test now covers it; apps need no wrapper.

## [0.21.2] - 2026-10-23

The command palette's search icon is configurable, and renders at its full
size.

### Added

- **`icon` on `<.command>`**: the search row's icon, `"hero-magnifying-glass"`
  by default. Any heroicon class `<.icon name>` takes (`-solid`, `-mini` and
  `-micro` too), e.g. `icon="hero-user-plus"`, or `icon={nil}` for none. Write
  it out in full so the app's Tailwind heroicons plugin generates it. Without
  `icon` the markup is unchanged.

### Fixed

- The command palette's search icon renders at its full 16px: the input took
  100% of the row and squeezed it to about 15.4px wide. The input now takes
  the row's free space instead (theme CSS only).

## [0.21.1] - 2026-10-23

A steadier server search: no empty strip while a search is pending, and
typed text survives a slow reply.

### Changed

- **`<.command on_search>` no longer shows an empty strip under the input
  while a search is pending.** What was on screen stays in view, dimmed,
  until the answer replaces it: the hint (typing the first letter), the empty
  text, or the last results. The list itself is hidden whenever it has no
  rows on screen (`aria-expanded` on the input follows it), so the hint and
  the empty text sit directly under the input.

### Fixed

- **`<.command on_search>` no longer clears what's being typed when a reply
  is slow.** LiveView sets the dialog's `open` attribute again, unchanged,
  when it unlocks the dialog after a pushed search; the hook took that for
  the palette opening, cleared the input and pushed an empty search. Only the
  attribute being added (a real open) resets the palette now.

## [0.21.0] - 2026-10-23

Server search in the command palette, for what only the server can search: a
directory, a remote API, a table too big to send to the browser. It is
opt-in; a `<.command>` without `on_search` renders and behaves as in 0.20.0.

### Added

- **`on_search="event"` on `<.command>`**: the hook stops filtering in the
  browser and pushes the trimmed text, `search_debounce` ms after the last
  keystroke (default 250), as that event with
  `%{"id" => id, "query" => text}`. The LiveView renders its results as the
  `<:item>`s and echoes the text they answer as `query` (required with
  `on_search`; nil before the first search). Items count only while `query`
  matches the input, so a reply to older text never shows as current.
  `phx-target` (e.g. `@myself`) sends the search, and the items' `phx-click`,
  to a LiveComponent. In a dead view the palette dispatches
  `shadcn:command-search` (`detail` is `{id, query}`); answer it by rendering
  the items and setting `data-query` on the dialog.
- **States, so the palette always says something**: `<:hint>` before anything
  is typed (never "No results found." there); while the reply is pending a
  spinner at the end of the input row, `aria-busy` on the list, and whatever
  was on screen stays, dimmed and inert (no active row, Enter does nothing);
  `<:empty>` (default "No results found.", also available without
  `on_search`) once the server has answered the current text with no items;
  else the items, the first one active, keyboard navigable as before. A
  re-render of the same answer keeps the active row.
- **Opening resets it**: the input clears and an empty search is pushed at
  once, so the server can drop the last results. Closing drops a search still
  waiting for its debounce.
- **Each answer is announced** in a polite `role="status"` region ("3
  results", or the empty text). LiveView leaves its text alone
  (`phx-update="ignore"`).
- **Opt-in `<.command>` item attributes**, as `<.dropdown_menu>` items have
  them; items without them render exactly as before:
  - `description` - a muted second line under the label (an email under a
    name).
  - `confirm` - renders `data-confirm`, asked by `phoenix_html`; the palette
    closes only once the person accepts, and cancelling keeps it open with the
    same results.
  - `values` - one `phx-value-<key>` per entry.
  - `disabled` - `aria-disabled="true"`, no click (a link or form item renders
    as an inert button), skipped by the arrow keys, 50% opacity.
- Theme classes: `.command-item-text` (the label, `.command-item-title`, over
  `.command-item-description`); `.command-item[aria-disabled="true"]` and
  `[data-command-list][aria-busy="true"] .command-item` are styled.
- Docs site: a "Server search" example on the Command page (answered by a
  stand-in in the static export), and `/lab/command-search`, a LiveView whose
  LiveComponent searches a made-up directory on the server.

## [0.20.0] - 2026-10-19

The app shell: the sidebar, phone dock, search, account menu and page header
a signed-in app needs, as one set of neutral components.
Everything is new or opt-in except the `<.command>` palette's shortcut
handling (see Changed).

### Added

- **`<.app_shell>`** (`ShadcnDaisyui.Components.Shell`, imported by
  `use ShadcnDaisyui.Components`): a signed-in app's whole shell.
  - Wide screens (from 48rem): a 16rem sidebar that collapses to a 3rem icon
    rail through `data-sidebar="collapsed"` on `<html>`, with a grab strip on
    its edge, a "Collapse sidebar ⌘B" row and tooltips on rail items. From the
    top: the `:header` slot, the search row (with its ⌘K hint) when `search`
    names a command dialog, the `nav` groups (small muted labels; the `active`
    item `aria-current="page"`, `bg-accent font-medium`), then the footer:
    `:footer_item`s, the collapse row, the `environment` badge and the account
    menu (initials, name, email; opens right of the sidebar, bottom-aligned).
  - Phones: a top row pinned while the page scrolls (`:phone_header`, then a
    search button), a bottom dock of up to four destinations (`bar`, default
    the first four of `more`) plus More, and the More sheet: the `more` groups
    (default `nav`), the footer items, then the account section.
  - The account menu's `:account_item`s (links with `navigate`/`patch`/`href`
    and `method`, or `phx-click` buttons; `soon`, `divider`, `destructive`)
    show in the dropdown (32px rows) and the More sheet (44px rows), with the
    theme row closing their first section.
  - `#main` is the one scroll region, with a 48rem reading width (a page
    child's own `max-w-*` wins), `wide` for full-width tables and `fill` for
    a table body that scrolls instead.
  - `nav` takes the shape a `Navigation` module returns:
    `[%{label, items: [%{id, label, short, path, icon}]}]`.
- **`<.app_shell_heading>`**: the top of the sidebar (a tile, title and
  subtitle; only the tile in the rail, with `tip` as its tooltip; `chevron`
  and the trigger attributes for a switcher). **`toggle_sidebar/1`**: the JS
  command that collapses or expands it.
- **`page_header/1` and `sticky_top/1` in `ShadcnDaisyui.CoreComponents`**,
  wrapped into your app's `CoreComponents` like `header/1` and overridable.
  `page_header` takes `crumbs` (`[%{label, path?}]`) rather than computing
  them: the last crumb with a `path` is the back link (Esc follows it outside
  fields, pickers, menus and open dialogs; `esc_back={false}` turns that off),
  and `back` makes it send an event instead. `badge`, `actions` and `below`
  slots; `id` (default `page-header`). `sticky_top` pins its content to the
  top of `#main` on the page colour and gets `data-stuck` (a line and
  `shadow-sm`) once `#main` has scrolled, falling back to the document's
  scroll outside the shell. The last crumb is always the current page. Hooks: `ShadcnStickyTop`, `ShadcnPageBack` (in
  `Hooks`; `initShadcnDaisyui()` wires them in dead views).
- **`ShadcnDaisyui.Components.theme_toggle/1`**: the system / light / dark
  toggle (`light` / `dark` theme names, default `shadcn` / `shadcn-dark`). It
  dispatches `phx:set-theme`, like Phoenix's own. Not imported by
  `use ShadcnDaisyui.Components`, because Phoenix 1.8 generates a
  `theme_toggle/1` in every app's `Layouts` and the import would clash with
  it. Call it by its full name, or `defdelegate` yours to it.
- **`<.command>` covers a search and a switcher**: `label` (the dialog's
  accessible name), `shortcut` (the Cmd/Ctrl letter that toggles it: `"k"` by
  default, `nil` for none), and items with an `id` that `navigate`, `patch`,
  `href`, or submit a form (`form`, `name`, `value`), besides `phx-click`. We
  extended `<.command>` rather than adding a `<.command_dialog>`: one palette
  component, and no clash with an app's own `command_dialog/1`.
- **Shell behaviour in `shadcn-daisyui.js`** (window listeners, so it works
  under a strict `script-src` CSP):
  - `shadcn:toggle-sidebar`, and Cmd/Ctrl+B outside fields on a page with a
    shell, toggle the sidebar and remember it in localStorage `shadcn:sidebar`.
  - `shadcn:show-dialog` opens its target dialog (the same as `show_modal/2`'s
    `shadcn:show-modal`).
  - On a page with a shell, plain dialogs close on a backdrop click (sheets,
    drawers and command dialogs already did), and every open dialog closes
    when LiveView navigates to another page (`phx:page-loading-start` with
    `kind: "redirect"`). A reconnect, a rejoin, a patch or `phx-page-loading`
    leaves them open.
- **`bg-page`**: base-100 with a 40% base-200 tint, as one solid colour so a
  pinned header can cover what scrolls under it (token `--page-background`,
  restated on every theme scope).
- **The pre-paint script is a setup rule**: the root layout sets `data-theme`
  and `data-sidebar` before first paint. `mix shadcn_daisyui.install` and
  `mix shadcn_daisyui.upgrade` add the sidebar line to Phoenix's theme
  script, or as a small script of its own when there is none, and leave a
  layout that already reads `shadcn:sidebar` alone.
- Docs: an "App shell" section and rows in `usage-rules.md` (the navigation
  guideline now points at `<.app_shell>`), and an App shell page in the docs
  site: a working shell on desktop and on a phone, `page_header` and the
  command dialog.

### Changed

- **The `<.command>` palette's shortcut**: the key listener is removed when the hook is destroyed, so
  a LiveView navigation no longer leaves one behind for a dialog that's gone.
  One listener serves every palette: a second ⌘K closes the palette (as in
  shadcn), and otherwise the last palette on the page with that letter opens,
  closing any other open dialog. Before, every `<.command>` on the page
  opened on ⌘K, stacked. The hook also reads its items live, so
  a patch that changes them is picked up (an open palette re-filters), and it
  keeps explicit item ids. Backwards compatible: `shortcut` defaults to `"k"`,
  and raw `data-command` markup without `data-shortcut` keeps ⌘K.
- `mix shadcn_daisyui.upgrade` patches the root layout in both install modes
  (it used to re-copy the assets of `--copy` installs only).
- `<.sidebar_layout>` and `<.sidebar_group>` are unchanged; their docs point
  signed-in apps at `<.app_shell>`.
- Dead views: a dock button that opens a popup (`aria-haspopup`, like the
  shell's More) no longer becomes the active dock item when tapped.
- `use ShadcnDaisyui.Components` also imports `app_shell/1`,
  `app_shell_heading/1` and `toggle_sidebar/1`, and your `CoreComponents` now
  exports `page_header/1` and `sticky_top/1`. A `CoreComponents` that already
  defines those two overrides them; a function with one of these names in
  another module that imports them must be renamed or removed.

### Moving an app onto `app_shell`

- **Delete**:
  - the shell markup in `Layouts.app/1`: the sidebar, phone row, dock, More
    sheet, user menu and their helpers. Render `<.app_shell>` with your
    navigation, header, footer items and account items instead.
  - the app's command dialog module: use `<.command id="search" label="Search">`,
    with `shortcut={nil}` on any other palette.
  - `page_header/1` and `sticky_top/1`: keep a thin `page_header` in your
    `CoreComponents` that computes `crumbs` from your navigation and calls
    `ShadcnDaisyui.CoreComponents.page_header/1`.
  - `theme_toggle/1`, or `defdelegate` it to `ShadcnDaisyui.Components`.
  - the shell part of `app.js`: the sidebar toggle and its Cmd/Ctrl+B
    listener, the show-dialog listener, the backdrop-click and
    `phx:page-loading-start` dialog closing. App-only listeners stay.
  - the `bg-page` `@utility` in `app.css`.
- **Rename**: an app's own shell events become `shadcn:toggle-sidebar` and
  `shadcn:show-dialog`, and the root layout's sidebar localStorage key becomes
  `shadcn:sidebar` (replace the line, or delete it and run
  `mix shadcn_daisyui.upgrade`).
- Shell ids: `shell`, `sidebar`, `main`, `nav-<id>`, `bar-<id>`, `bar-more`,
  `more-nav`, `user-menu`, `account-phone`, `search-open`, `sidebar-toggle`,
  `phone-header` and `environment-badge`. Account items are
  `user-menu-<id>` / `account-phone-<id>`, footer items `<id>` / `<id>-phone`.

## [0.19.0] - 2026-10-11

A creatable combobox, a fix for form controls that ignored LiveView
re-renders, and an alert that can hold actions and an icon. `create`,
`<:actions>` and `<:icon>` are opt-in; nothing existing needs a change.

### Added

- **`create` on `<.combobox>`** (shadcn's creatable pattern): when the search
  text matches no option label exactly (case and surrounding spaces ignored),
  a last `Add "<text>"` row with a plus icon appears, and when nothing matches
  it is the only row, replacing `empty`. Choosing it (click, Enter, or arrow
  keys to it) closes the list, shows the trimmed text as the selection and
  posts it like any value (`input` + `change` on the hidden input, so
  `phx-change` fires). `on_create="event"` also pushes
  `%{"id" => id, "value" => text}` so the app can save the new option and
  re-render the slots; the server's re-render wins, as for every pick. With
  `multiple`, Add ticks the new value, clears the search and keeps the list
  open. Blank text, an exact match and text over `create_max` (default 80,
  also the search box's `maxlength`) never offer Add. `create_label` sets the
  row text (default `Add "%{value}"`). The row is a `role="option"`, announced
  by its label and reachable through `aria-activedescendant` like the others.
  A value no option carries (just added, or saved but no longer in the list)
  still shows as the selection and as a checked row, and a
  `combobox-create` event with `{ value }` bubbles from the root.
- **`<:icon>` and `<:actions>` on `<.alert>`**, laid out like shadcn's alert:
  a 16px icon left of the title and description, and actions to the right of
  the text from `sm` (640px), below it and aligned with it on phones. Theme
  classes: `.alert-icon`, `.alert-content`, `.alert-actions`; hand-written
  daisyUI `.alert` markup without them keeps daisyUI's row layout.
- `<.radio_group>` label rows are 44px tall on touch (`pointer: coarse`), with
  desktop density unchanged. Theme class: `.radio-group`. Apps can drop their
  own `[&_label]:min-h-11 [&_label]:py-2`.
- Docs: a "Creatable (add a value)" Insurer example on the Combobox page, a
  "With an action" example and slot props on the Alert page, usage rules rows
  for `<.combobox create>` and the alert slots, and a creatable insurer
  combobox in the `/lab/csp` LiveView patch harness.

### Fixed

- **`<.switch>`, `<.checkbox>` and `<.radio_group>` kept their first-render
  state on LiveView re-renders.** `checked` and the field-derived `id`, `name`
  and `value` were set with `Map.update!/3`, which LiveView's change tracking
  doesn't see, so a `phx-change` that flipped a boolean (or changed the picked
  radio) never patched the control, even while a `<.reveal>` driven by the same
  value opened. They now go through `assign/3`, which also fixes
  `<.native_select>` and `<.textarea>` (same `apply_field/1`). An explicit
  `checked` attr still wins over the field, as does `value` on the radio group.
  LiveView tests in the demo app cover all five controls.
- `<.alert>` rendered its inner block in a `<p>`, so a description with a
  `<div>` or a button nested invalid HTML. It is now a `<div>` with the same
  text styles.
- The select/combobox hook now works on pages that also run
  `initShadcnDaisyui()` before LiveView mounts it: the hook attaches to the
  existing picker (needed for `on_create` to push).

## [0.18.0] - 2026-10-10

A time picker. `<.time_picker>` is new; nothing existing changes.

### Added

- **`<.time_picker>`**: a field-style trigger (clock icon, formatted time or
  placeholder) that opens scrollable Hours, Minutes, optional Seconds and
  AM/PM columns in a popover. Bind it with `field` (or `name` + `value`, a
  `Time` or ISO string); the hidden input posts a 24-hour `HH:MM`
  (`HH:MM:SS` with `seconds`) that an Ecto `:time` field casts, and every
  pick dispatches `input` + `change`. `hour_cycle={24}` drops AM/PM,
  `minute_step` sets the minute grid, `full_width` gives a 44px touch
  trigger. Each column is a `role="listbox"`: Up/Down pick, Left/Right move
  between columns, Enter or Esc closes. Opening scrolls every column to its
  value. The open popover and label survive LiveView patches and a changed
  server value wins; a `time-change` event with `{ value }` bubbles. Hook:
  `ShadcnTimePicker`. Theme classes: `.time-columns`, `.time-col`,
  `.time-option`.
- Docs: a Time Picker page under Forms & inputs.

## [0.17.0] - 2026-10-10

`<.accordion>` gets two opt-ins that turn it into a full section card: a
`<:header>` slot and `flush` rows. Both default to off, and an accordion that
uses neither renders the same markup as 0.16.1 (a test pins that output).

### Added

- **`<:header>`** on `<.accordion>`: content above the rows inside the same
  card, padded like a card body (a `card_title`, a `card_description`, maybe
  an action).
- **`flush`** on `<.accordion>`: rows run edge to edge. The card keeps no
  horizontal padding around them; each trigger and its open content carry the
  card body's 24px inset inside the row, and the chevron moves in with it. A
  1px `border-border` line separates the header from the first row and each
  row from the next, reaching both edges like table rows in a card, with none
  under the last row. The keyboard focus ring is inset so the card doesn't
  clip it, and the first and last rows round with the card's corners. Theme
  classes: `.accordion-flush`, `.accordion-header`, `.accordion-rows`.
- Docs: a "Section card (header + flush rows)" accordion example.

## [0.16.1] - 2026-10-10

Test-only release: no changes to the components, CSS or JS.

### Fixed

- The toast-layer browser test no longer fails intermittently in a full
  parallel run. It waited a fixed 450ms for a toast to enter, and under load
  the enter transition could start later, leaving the toast below the
  viewport when it was hit-tested. It now waits until the toast has settled
  (5s deadline).

## [0.16.0] - 2026-10-10

`<.dropdown_menu>` items get opt-in attributes for row-actions menus: a
destructive variant, a confirm prompt, extra event values, an id and a
disabled state, plus a menu-level `close_on_select`. All default to off, and an
item that doesn't use them renders the same markup, classes and events as
0.15.0 (a test pins that output).

### Added

- **`<:item variant="destructive">`**: `text-destructive`, with the hover /
  focus fill tinted like shadcn's `DropdownMenuItem variant="destructive"`
  (destructive at 10%, 20% in dark), via a new per-theme token
  `--menu-destructive-hover`, so a light island in a dark page (and the
  reverse) gets its own tint.
- **`<:item confirm="…">`**: renders `data-confirm`, so the browser asks
  before `phx-click` is sent (phoenix_html, imported in a stock Phoenix
  `app.js`). Name the object: "Remove Acme Marketing from Pat?".
- **`<:item values={%{…}}>`**: one `phx-value-<key>` per entry, for events
  that need more than an id. `phx-value-id` keeps working; when both are
  given, `values` wins for its own keys only.
- **`<:item id="…">`**: rendered on the item, for tests and focus.
- **`<:item disabled>`**: `aria-disabled="true"`, no `phx-click` or
  `data-confirm`, the variant's colors at 50% opacity and no pointer events.
- **`close_on_select`** on `<.dropdown_menu>`: the menu closes once an item is
  chosen (default unchanged: focus keeps it open until it blurs). One
  delegated listener in `shadcn-daisyui.js`, CSP-safe, no inline handlers.

### Fixed

- Clicking the placeholder / value text of a `<.select>` or `<.combobox>`
  trigger now opens it. Opening re-renders the label, which detached the
  clicked element, so the outside-click check closed the panel straight away.
  The date picker, date range popover and the docs data table's faceted filter
  use the same click-path check now.

## [0.15.0] - 2026-10-10

`<.sheet>` and `<.drawer>` get a header and a footer that stay put while only
the body scrolls, like shadcn's `SheetHeader` / `SheetFooter`.

### Added

- **`<:footer>` slot** on `<.sheet>` and `<.drawer>`: pinned to the bottom, a
  row (`flex items-center gap-2`) with the header's horizontal padding and
  safe-area padding at the bottom on phones (`env(safe-area-inset-bottom)`).
  With a short body the footer still sits at the bottom of the sheet. Typical
  footer: a ghost "Clear all" on the left and the primary action on the right
  (`ml-auto`; `grow sm:grow-0` lets it take the remaining width on phones).
- **`<:header>` slot** on both for content under the description that also
  stays put (e.g. a search box).
- `<.drawer>` gains `<:title>` and `<:description>` (centred on compact, start
  aligned from `sm`).
- **Scroll-edge lines**: a 1px `border-border` line between the body and the
  header / footer, shown only while content is scrolled under it (none at the
  top, none at the end, none when the body fits). `shadcn-daisyui.js` sets
  `data-scroll-top` / `data-scroll-bottom` on the dialog from the body's
  scroll position and size (a ResizeObserver, so LiveView patches that grow or
  shrink the body update it); the components keep both attributes across
  patches. No shadows, no motion, CSP-safe.
- Class recipe for raw HTML: `.sheet-header` / `.sheet-body` / `.sheet-footer`
  (and `.drawer-handle` / `.drawer-header` / `.drawer-body` / `.drawer-footer`)
  as direct children of the `<dialog>`.
- Docs: a long "Filters" sheet example (search in the header, "Clear all" and
  "Show 24 results" in the footer); the Default sheet and drawer examples use
  the footer. `/lab/csp`'s sheet is long enough to scroll and has a footer, to
  prove scroll position and edge lines survive patches.

### Changed

- **Sheet layout**: the sheet is a full-height column; the header, body and
  footer are sections and only the body scrolls (`min-height: 0; flex: 1;
  overflow-y: auto`), not the whole dialog. The body content renders inside
  `.sheet-body > div`. The drawer body scrolls the same way once the drawer
  reaches 85vh.
- The drawer's grab handle is now `.drawer-handle` (theme CSS) instead of a
  utility class list.
- Raw `<dialog class="sheet">` / `class="drawer-bottom"` markup without the
  section classes keeps the old padded, whole-dialog-scrolls behaviour.

## [0.14.0] - 2026-10-09

Chips animate in and out, and a closing `<.reveal>` collapses around its
last chip instead of snapping shut.

### Added

- **Chip motion** (`<.chip_row>`, `ShadcnChipRow` / `initShadcnDaisyui()`):
  a chip added after mount scales and fades in (`scale` 0.9 → 1 + opacity,
  150ms ease-out) and the chips, "+N" and actions after it slide over (FLIP
  on `translate`). A removed chip leaves the flow, scales and fades out where
  it stood while its neighbours slide into its place; "+N" recounts once it
  is gone, and a chip pulled out of "+N" then fades in. Removing `:action`
  content animates the same way. Works for LiveView patches, the hook's own
  removals in dead views, and chips other scripts add or remove (a
  MutationObserver). Transform and opacity only, through the Web Animations
  API (CSP-safe); instant under reduced motion. The first render is not
  animated.
- Each chip, its popover copy and the actions wrapper render a `phx-remove`
  (`JS.dispatch("chip-exit")` + a 180ms `JS.transition`), so LiveView keeps a
  removed chip for the length of a reveal collapse. When `open` turns false
  in the patch that removes the last chip, the reveal shrinks with the chip
  still visible inside it, as one motion.
- Docs: an "Add and remove (animated)" chip row example (adds chips, removes
  them including the last one, which closes its reveal), and the pattern in
  the reveal docs, `usage-rules.md` and `usage-rules/styles-motion.md` (a new
  "chip in / out" tier). `/lab/csp` gains an "Add a label" button.

### Changed

- **Chip DOM ids follow the chip's `value`** (`<id>-chip-v-<value>`, with a
  hash suffix when the value has characters outside `[A-Za-z0-9_-]`), and
  the chip `<li>` now carries the id. Index ids made a patch that removed one
  chip morph every later chip and drop the last node. Chips without a
  `value` keep index ids - pass `value` to get correct exit animations.
- The actions wrapper has an id (`<id>-actions`). `.chip-row`,
  `.chip-row-chips` and the popover list are `position: relative` (a leaving
  chip is positioned in them).
- `ShadcnChipRow` gains `beforeUpdate()` (records chip positions before a
  patch); `updated()` re-fits on a microtask so `phx-remove` exits are known
  first. Keyboard navigation and focus restoration skip leaving chips; focus
  moves off a removed chip as its exit starts.

## [0.13.0] - 2026-10-09

Tabs, outline buttons and fields follow shadcn's default (Vega) style, so a
toolbar of them reads as one family in light and dark.

### Changed

- **Tabs** (`.tabs-box` / `.tab`, so `<.tabs>`, `<.tab_nav>` and the recipe):
  the list is `h-9 p-[3px] rounded-lg bg-muted` and triggers fill it less 1px
  (29px, was 28px) with a transparent 1px border. Inactive text is
  `foreground/60` in light and `muted-foreground` in dark, hover `foreground`.
  The active tab stays `bg-background` + `shadow-sm` in light; in dark it is
  `bg-input/30` with a `border-input` border (it was `bg-background`, darker
  than the list). The tab nav's More trigger follows the same rules. A
  `<.tabs>` list holding its panels still grows to fit them.
- **`btn-outline`** (and every trigger using it, e.g. `<.dropdown_menu>`): dark
  is `bg-input/30 border-input`, hover `bg-input/50`, matching fields. Light
  stays `bg-background border-border shadow-xs`; hover is now `bg-muted` with
  `text-foreground` (was `accent` / `accent-foreground`, the same colors in
  the default theme).
- **Light field fill is transparent.** `--input-background` defaults to
  `transparent` in light (was `var(--background)`), so `.input`, `.select`,
  `.textarea`, `.file-input`, OTP slots and the `<.select>` / `<.combobox>` /
  date triggers take the card or muted surface under them, like shadcn's.
  Override `--input-background` to tint fields as before. Dark is unchanged
  (`input/30`).
- The light/dark fills for outline buttons and tabs come from new derived
  variables (`--outline-background`, `--outline-border`, `--outline-hover`,
  `--tab-foreground`, `--tab-active-background`, `--tab-active-border`), keyed
  on the theme name (`*-dark`). Brand themes get them without restating, and a
  light panel inside a dark page (or the reverse) resolves its own theme. The
  field-trigger hover uses `--outline-hover` (dark is still `input/50`).

### Fixed

- `<.select>` / `<.combobox>` placeholders and the date picker label truncate
  on one line instead of wrapping in a narrow trigger (which made it taller
  than the fields beside it). Field-style triggers never wrap.
- The docs' "Fields on every surface" panels: the pickers are `full_width`,
  so they no longer overflow their grid cells.

### Added

- Docs: a toolbar (tabs, search, outline button, outline dropdown, primary
  button) side by side in light and dark, on the page and on a card, on the
  Dark mode page.
- A headless-Chrome test that compares the toolbar's computed colors with the
  shadcn recipe values in both themes, including a light panel inside a dark
  page and the reverse.

## [0.12.0] - 2026-10-09

Toasts and flashes show above sheets, dialogs, drawers and the command
palette, and stay clickable there.

### Added

- **Toasts in the top layer, above open modals.** Toasts render in a
  `popover="manual"` layer in the browser's top layer (UA popover styles
  cleared, placement unchanged). A modal `<dialog>` makes everything outside
  it inert, even a popover painted above it, so while a modal is open the
  layer moves into the topmost one and is shown again (re-raised). It follows
  `shadcn:show-modal`, the dialog `toggle` / `close` events, and any
  `showModal()` call (via the `open` attribute). Toasts stay clickable and
  swipeable above the backdrop, never take focus, and Esc still closes the
  modal, not the toast.
- `<.dialog>`, `<.sheet>`, `<.drawer>` and `<.command>` render an empty
  `<div id="…-toasts" data-toast-host phx-update="ignore">` slot, so LiveView
  patches inside an open modal leave the toasts alone.
- **Flash as Sonner.** `<.flash>` (`ShadcnDaisyui.CoreComponents`) renders as
  a Sonner toast, so apps keep Phoenix's generated `Layouts.flash_group` and
  don't override `flash/1`. Info shows a success check and clears after
  5 seconds (`duration`), paused on hover or focus; errors stay until closed.
  Closing or timing out pushes `lv:clear-flash`. The reconnect flashes
  (`hidden` toggled by `phx-disconnected` / `phx-connected`) show and hide as
  toasts. Without the JS, the flash renders in place.
- `position` on `<.flash>` and `<.flash_group>`, same values as `<.toaster>`
  (default `bottom-right`).
- On compact screens (under 640px), bottom toasts and flashes sit above the
  page's bottom `dock`.
- Sonner's `onDismiss` / `onAutoClose` toast options.

### Changed

- Each toast carries its role: `role="alert"` (assertive) for error toasts,
  `role="status"` otherwise. The JS-built layer is the labelled
  "Notifications alt+T" live region; the `<.toaster>` section is now a hidden
  options holder.
- `<.flash>` markup: the role is on the notice inside, not the positioned
  container, and the close button (`data-flash-close`) carries the
  `phx-click`, not the whole flash. Info uses `hero-check-circle-solid`,
  error `hero-x-circle-solid`.
- The `ShadcnToaster` hook is optional: server toasts arrive through a
  `phx:shadcn:toast` window listener.

### Fixed

- `push_toast/3` toasts could silently never appear on LiveView pages. The
  toaster sits in the root layout, outside every LiveView, where LiveView
  often doesn't mount its hook.
- A `push_toast/3` `action` / `cancel` `event` never reached the server
  ("unable to push hook event. LiveView not connected"). It is now pushed to
  the page's main LiveView.

## [0.11.0] - 2026-10-09

Sheet width is settable, and matches shadcn's Sheet.

### Added

- `<.sheet size="sm|default|lg|xl">` (20rem, 24rem, 32rem, 40rem from the `sm`
  breakpoint), via `sheet-sm` / `sheet-lg` / `sheet-xl` classes that set the
  new `--sheet-width` variable. Width classes (`sm:w-[28rem]`, `max-w-*`) and
  `[--sheet-width:…]` on the sheet also work now.

### Changed

- `dialog.sheet` is 75% wide on phones and 24rem from `sm` (shadcn's
  `w-3/4 sm:max-w-sm`), was a fixed 20rem. Pass `size="sm"` for the old
  width. Still capped at 90vw, slide animation unchanged.

### Fixed

- `<.sheet class="sm:w-96">` (any width class) had no effect, because the
  sheet's width was set outside any CSS layer and beat every utility. The
  width now lives in `@layer components`.

## [0.10.1] - 2026-10-09

Fixes a 0.10.0 regression that broke every `<.chip_row>`.

### Fixed

- `<.chip_row>` threw `ReferenceError: collapsed is not defined` on mount,
  resize and every LiveView patch (aborting the rest of the patch), so rows
  never fit and "+N" never appeared. The chip row's fit referenced the tab
  nav's new collapsed state; a chip row never collapses, so it now only sets
  `data-squeezed`. `<.tab_nav>` is unaffected.

### Added

- A browser test (`test/shadcn_daisyui/js/`) that mounts the real chip row and
  tab nav markup with the real JS in headless Chrome, driven by a small
  dependency-free Node script; it is skipped when Node or Chrome is missing.

## [0.10.0] - 2026-10-09

`<.tab_nav>` degrades cleanly on very narrow widths.

### Added

- **Collapsed `<.tab_nav>`.** When the active tab and the More trigger don't
  fit side by side, every tab now folds into the menu and the trigger names
  the active tab with its count (e.g. "Needs a call 17 ▾"), styled as the
  active tab. If even that is too wide the label truncates with an ellipsis;
  the count and chevron never clip. The menu lists every tab in order with
  the active one checked. The hook sets `data-collapsed` on the root (kept
  across LiveView patches); wider rows behave exactly as before. Plain-HTML
  recipes: the trigger's default label spans carry `data-tab-nav-default` and
  the active tab's label and count are added as `data-tab-nav-current` spans.
- Docs: a "Narrow: everything in the menu" Tab Nav example whose preview
  starts at 25% width (examples can now set a starting slider `width`).

### Fixed

- A More trigger wider than the row (no active tab, long active menu item)
  now truncates its label instead of overflowing the row.

## [0.9.0] - 2026-10-09

Dropdown menu fixes: icon-only triggers and a consistent stacking order for
floating content.

### Added

- **`chevron` on `<.dropdown_menu>`** (default `true`): `chevron={false}` drops
  the trailing chevron for icon-only triggers such as a ⋯ row-actions button.
  New **`aria-label`** attr names the trigger itself (it previously fell
  through to the wrapper). Documented with
  `trigger_class="btn btn-ghost btn-square btn-sm"`; the docs page gains an
  "Icon-only trigger" example and a props table.
- **Stacking layers** in `usage-rules/styles-shape-elevation.md` (and
  `usage-rules.md`): in-page sticky layers (table headers, toolbars, bottom
  bars) `z-10`, floating content `z-50`, modals in the browser's top layer.

### Fixed

- **One floating layer, `z-50`, above sticky layers.** Floating surfaces sat
  at mixed levels: `<.dropdown_menu>` and `<.popover>` carried a `z-10` class
  that never applied (daisyUI pins `.dropdown .dropdown-content` to `z-999` at
  a higher specificity), and the select / combobox / date-picker / date-range
  panels, the tab-nav More menu and the chip-row popover used `z-30`. All of
  them, like the context menu, now use `z-50`: the components' markup says
  `z-50`, the theme sets `.dropdown .dropdown-content` to 50 (down from
  daisyUI's 999), and `.popover-panel` gets a zero-specificity `z-index: 50`
  default for plain-HTML recipes. Docs recipes updated to match. The
  elevation rules also explain the usual real cause of a menu hidden under a
  sticky header: an ancestor that creates a stacking context.

## [0.8.0] - 2026-10-09

Width-aware rows and a sanctioned collapsing-row animation. New docs pages:
**Tab Nav** (`/docs/components/tab-nav`), **Chip Row** (`/docs/components/chip-row`)
and **Reveal** (`/docs/components/reveal`), each with specs, accessibility and
SwiftUI notes. Overflow examples get a preview-width slider.

### Added

- **`<.tab_nav>`** (`ShadcnTabNav` hook): a row of link tabs (`navigate` /
  `patch` / `href`, optional `count` pill, `active`) in the boxed tabs look.
  Tabs show while they fit; the ones that would be squeezed move, in order,
  into a trailing More menu (floating-content panel). `:menu_item` slots add
  extra entries (`group` sections such as "Mine" / "Shared", `icon`, `active`),
  e.g. "Manage views…". The active tab always stays visible, swapping out the
  last visible one; an active `:menu_item` names the More trigger ("More: Open
  bugs"). Re-fits on resize (ResizeObserver), after web fonts load and after
  LiveView patches (`updated()`), in one pass before paint, so the row never
  jumps; until the hook has measured, tabs clip instead of wrapping. Keyboard:
  Left / Right / Home / End across the tabs and into More, Down / Enter / Space
  opens the menu and focuses its first link, arrows inside, Esc returns to More
  (without closing a surrounding sheet). `<nav aria-label>` + `aria-current`,
  disclosure button (`aria-expanded`, `aria-controls`); 40px tabs and 44px
  menu rows on touch.
- **`<.chip_row>`** (`ShadcnChipRow` hook): one line of removable badge chips
  (`<:chip value on_remove remove_label removable>`, `variant="secondary|outline"`).
  Chips that don't fit collapse into a "+N" chip (named "Show N more") that
  opens a popover listing them, each still removable; `<:action>` content (e.g.
  "Clear all") always keeps its space. Remove buttons are named "Remove" plus
  the chip text. In LiveView `on_remove` is a `phx-click`; without it the hook
  dispatches a cancelable `chip-remove` event (`{ value, index }`) and removes
  the chip itself, and `data-chip-row-clear` buttons do the same for every chip
  (`chip-clear`). After a removal focus moves to the chip that took its place,
  then +N, then the last chip. 32px chips and 44px hit areas on touch.
- **`<.reveal open>`** and the `.reveal` / `.reveal-track` recipe: slides a row
  open and closed with `grid-template-rows` 0fr ↔ 1fr plus opacity, 180ms
  ease-out, no transition under reduced motion. Closed content is
  `visibility: hidden` (out of the tab order and the a11y tree); once open the
  track stops clipping, so a popover inside (the chip row's +N) isn't cut off.
  The server owns `open`; for client toggles, `<button data-reveal-toggle="id">`
  (CSP-safe delegated listener, sets `aria-expanded` / `aria-controls`) with
  `client` on the reveal so patches keep its state.
- `/lab/csp` now exercises the tab nav (counts change width every tick, a
  `?view=` patch per tab) and a chip row of the active filters inside a reveal
  (server-side removal).

### Changed

- **Motion rules** (`usage-rules/styles-motion.md`): the collapsing-row reveal
  is the one sanctioned layout animation, for rows that appear and disappear in
  the page flow (filter chips, inline alerts, bulk-action bars), the way the
  accordion / collapse already animates. New "row reveal" tier in the table and
  on the Motion guide page, with a live sample.
- **Navigation rules**: in-page link-tab rows are `<.tab_nav>`; tab rows never
  wrap or scroll. `usage-rules.md` gains the three components, the reveal
  recipe and the non-negotiables for overflowing and collapsing rows.

## [0.7.0] - 2026-10-09

Multi-select and form-bound date ranges, matching shadcn-svelte (bits-ui
`Select type="multiple"` and the data-table faceted filter: Popover + Command
with checkbox rows). New docs pages: **Multi Select** (`/docs/components/multi-select`)
and **Date Range Picker** (`/docs/components/date-range-picker`), each with specs,
accessibility and SwiftUI notes.

### Added

- **`multiple` on `<.select>` and `<.combobox>`** (not a new component). Options
  become checkbox rows (16px primary box, filled when selected), the list stays
  open while toggling, and a Clear row (`clear_label`) appears once anything is
  selected. The trigger shows the placeholder, or up to two selected labels then
  a muted "+N". `<.combobox multiple>` keeps its search box (Space types, Enter
  toggles). Keyboard: arrows, Home/End (select), Space/Enter toggle, Tab to Clear,
  Esc closes (without closing a surrounding sheet).
- **Form binding for multiple**: `value` takes a list; the component emits an
  always-present `name=""` input plus one `name[]` input per value, so params are
  `["a", "b"]`, and `""` when cleared (Ecto casts it to the field default). Every
  toggle dispatches `input` + `change` on the form, so `phx-change` fires. A
  `select-change` / `combobox-change` event with `{ value }` bubbles from the root.
- **`field` on `<.select>` and `<.combobox>`** (single and multiple): derives
  name and value, gives the trigger the field id (so `<.label for>` / `<.field>`
  name it), and sets `aria-invalid` (destructive border and ring) once the field
  is used and has errors.
- **`count` on `:option`** - a right-aligned muted `font-mono text-xs` number, as
  in the faceted filter.
- `full_width`, `disabled`, `aria-label` / `aria-labelledby` on both pickers;
  `search_placeholder` and `empty` on the combobox.
- **`<.date_range>` form binding**: `start_name` / `end_name` + `start` / `end`
  (ISO `YYYY-MM-DD` hidden inputs, like `<.range_calendar>`). They dispatch
  `input` + `change` once per complete range (two days or a preset), not per
  click; a half-picked range is dropped on close. The label is server-rendered,
  and `range-change` bubbles with `{ start, end }`. Also `months` (default 2).
- **`<:preset>` slots on `<.date_range>`**: `<:preset label="This month" start end>`,
  or `<:preset label="Last 7 days" days={7}>` computed in the browser (for cached
  and static pages). A column beside the calendar, wrapping above it on compact.
- **Customizable native select**: where `appearance: base-select` is supported
  (Chrome 135+), `.select`'s `::picker(select)` uses the floating-content recipe
  (popover surface, `ring-1 ring-foreground/10`, `shadow-md`, `rounded-md`, `p-1`),
  options get accent highlight, `rounded-sm` and the check on the right, and the
  duplicate `::picker-icon` is hidden. daisyUI >= 5.1 opts `.select` into
  base-select with its own picker look; this replaces it. `multiple` / `size`
  list boxes keep native rendering.

### Changed

- **Select / combobox / date-picker / date-range state survives LiveView
  patches.** The hooks now implement `updated()`: an open list or popover, the
  label, checks, search text and hidden inputs are re-applied after every patch.
  The server's value wins whenever it changes (a reset, a cap); echoes of the
  user's own changes are ignored, so fast toggling never snaps back.
- Select and combobox share one JS engine with delegated listeners, so options
  the server adds or replaces keep working. The trigger label is the option's
  text (it was the `value`), rendered on the server for a preselected value.
- Select triggers are `role="combobox"` (bits-ui), option rows are
  `tabindex="-1"`, and clicking a row no longer moves focus off the trigger.
- Option rows are 44px tall on touch (`pointer: coarse`), single and multiple.
- `<.date_picker>` / `<.date_range>`: Esc closes the popover, and opening with
  the keyboard focuses the calendar.

### Fixed

- The combobox search box no longer triggers the surrounding form's
  `phx-change` on every keystroke.
- `<.calendar>`, `<.date_picker>` and `<.date_range>` calendars are no longer
  wiped by a LiveView patch (`phx-update="ignore"` on the JS-built grid).
- `initShadcnDaisyui()` plus the LiveView hooks no longer double-bind the select,
  combobox and date pickers on the same element.

### Docs

- The strict-CSP LiveView lab (`/lab/csp`) gains a form with a multiple select,
  a multiple combobox whose counts change on every tick, and a bound date range
  with presets, to prove open state, `phx-change` and server resets under patches.
- Select, Combobox, Date Picker and Select Native pages: multiple / form / props
  notes, and stale specs refreshed (floating ring instead of a border, 44px touch
  rows, Esc on date pickers).
- The docs site no longer uses inline event handlers anywhere except the
  deliberate canary on `/docs/dark-mode`. Sonner, Attachment, Message, Bubble
  and Marker previews use `data-toast*` attributes, the Range Calendar booking
  form uses `data-demo-booking`, and the motion guide's replay buttons use
  `data-motion-play`, each handled by a delegated listener in the demo's
  `app.js`. A test sweeps every exported page for `on*=` attributes.

## [0.6.0] - 2026-10-09

Dark-mode and CSP parity with shadcn-svelte's neutral dark theme
(`registry-base-colors.ts`, `style-vega.css` and its popover, dropdown-menu,
dialog, sheet, select, tooltip and command components). The shadcn token values
themselves are unchanged - they already matched. See the new **Dark mode & CSP**
docs page (`/docs/dark-mode`) for every change side by side in light and dark.

### Breaking

- **Requires `phoenix_live_view ~> 1.1`** (was `~> 1.0`). The overlay components
  now open/close through `Phoenix.LiveView.JS` and keep `open` with
  `JS.ignore_attributes/1`, both of which need 1.1. The page must call
  `liveSocket.connect()` (Phoenix's default `app.js` does; LiveView 1.1 runs JS
  commands on dead views too). Without a LiveSocket, open dialogs with
  `el.showModal()` or invoker commands (`<button commandfor="id" command="show-modal">`).
- **Brand themes generated before 0.6.0** carry a copy of the old dark block, so
  they keep the old dark field fill and base-200/base-300. To adopt the fixes,
  replace these three lines in your `[data-theme="<brand>-dark"]` block:
  `--input-background: color-mix(in oklab, var(--input) 30%, transparent);`,
  `--color-base-200: var(--muted);`, `--color-base-300: var(--border-color);`
  (or regenerate with `mix shadcn_daisyui.gen.theme`).

### Changed

- **Dark form fields** use shadcn's `dark:bg-input/30`.
  `--input-background` (dark): `var(--background)` (oklch 0.145, darker than
  cards and popovers) → `color-mix(in oklab, var(--input) 30%, transparent)`.
  Applies to `.input`, `.select`, `.textarea`, `.file-input`, the
  `<.select>` / `<.combobox>` / date-picker / date-range triggers and the OTP
  slots, on the page, on cards and inside sheets, dialogs and popovers. Light
  mode is unchanged.
- **Custom select / combobox / date-picker / date-range triggers**: border
  `var(--border-color)` → `var(--input)` (the field border; identical in light,
  white/10% → white/15% in dark); dark hover `var(--accent)` →
  `color-mix(in oklab, var(--input) 50%, transparent)` (shadcn `dark:hover:bg-input/50`).
- **OTP slot**: background `transparent` → `var(--input-background)`, and it now
  carries `shadow-xs` like the other fields.
- **`--color-base-200` (dark)**: `oklch(0.205 0 0)` → `var(--muted)` (0.269).
  It equalled `--card`/`--popover`, so `bg-base-200` hover and selected fills were
  invisible on cards and in popovers. Side effects: daisyUI's plain `.btn`,
  zebra rows, pinned table columns and disabled fields step up to 0.269 too.
- **`--color-base-300` (dark)**: `oklch(0.269 0 0)` → `var(--border-color)`
  (`oklch(1 0 0 / 10%)`), so `border-base-300` matches shadcn's translucent
  border. Nothing in the package uses base-300 as a fill except daisyUI's
  `.avatar-offline` dot, which is now pinned to `var(--muted)` in dark (it would
  have gone see-through), and the drawer grab handle, now `bg-muted`. Zebra-row
  hover and daisyUI tab borders become translucent, as intended.
- **One modal backdrop**: `.modal` `oklch(0 0 0 / 0.4)` and the `dialog.sheet`,
  `dialog.drawer-bottom`, `dialog.command-dialog` `::backdrop`s
  `rgb(0 0 0 / 0.5)` → all `oklch(0 0 0 / 0.5)`. This follows shadcn/ui's
  `bg-black/50` rather than vega's `bg-black/10` + `backdrop-blur-xs`: blur
  repaints everything behind the overlay on every frame of the 300ms
  sheet/drawer slide, and black/10 leaves too little separation for the flat
  surfaces this package uses elsewhere.
- **Floating content** (`.dropdown-content.menu`, non-menu `.dropdown-content`
  popovers, `.popover-panel` select/combobox/date panels, `.context-menu`):
  `1px solid var(--border-color)` + `shadow-sm` → no border, a 1px
  `ring-foreground/10` (`0 0 0 1px color-mix(in oklab, var(--foreground) 10%, transparent)`)
  + `shadow-md` (`0 4px 6px -1px / 0 2px 4px -2px`, 10% black).
- **`.modal-box`**: `rounded-lg` + 1px border + `shadow-sm` → `rounded-xl`, the
  same 1px ring, `shadow-lg`.
- **Command dialog**: `rounded-lg` + 1px border + `shadow-sm` → `rounded-xl`,
  ring, `shadow-lg` (vega's `rounded-xl` command dialog).
- **Sheet and drawer**: `shadow-sm` → `shadow-lg` (shadcn's sheet).
- **Tooltip**: background `var(--primary)` / text `var(--primary-foreground)` →
  `var(--foreground)` / `var(--background)` (`bg-foreground text-background`).
- New shadow tokens `--shadow-md` and `--shadow-lg` (Tailwind v4 values) beside
  `--shadow-xs`/`--shadow-sm`.
- Usage rules: the elevation ladder (`styles-shape-elevation.md`) now has a
  floating level (`shadow-md` + ring) and an overlay level (`bg-black/50` +
  `shadow-lg`); popovers and menus are `rounded-md` and dialogs `rounded-xl`, as
  the CSS already rendered. `styles-color.md`, the main Theme tokens section and
  the recipes now say `border-border` for borders, `bg-muted`/`bg-accent` for
  hover and selected states, and never `bg-base-300` as a fill.

### Fixed

- **Strict CSP**: no component renders an inline event handler any more, so they
  work under `script-src 'self' 'nonce-…'`. `<.dialog>`, `<.sheet>`, `<.drawer>`
  and `<.command>` triggers use `phx-click={show_modal(id)}`, the sheet's close
  button `hide_modal(id)`, and backdrop-click closing moved from per-element
  `onclick` into one delegated listener in `shadcn-daisyui.js` (for `.sheet`,
  `.drawer-bottom`, `.command-dialog`). Esc still closes natively.
- Clicking a sheet's or drawer's own padding no longer closes it. The old inline
  check (`event.target === this`) treated the panel's padding as backdrop; the
  listener now compares the click point with the panel rect.
- Every modal `<dialog>` carries `phx-mounted={JS.ignore_attributes(["open"])}`,
  so an open dialog stays open when a LiveView patch re-renders it.
- Docs recipes for dialog, alert dialog, sheet, drawer and command open/close
  with invoker commands (`commandfor` / `command`) instead of `onclick`.
- Docs site: the theme toggle no longer reverts to light on every page load (the
  root layout hardcoded `data-theme`, which made the stored choice unreachable).

### Docs

- New `/docs/dark-mode` page: the before/after table above, fields on page / card
  / popover, hover and selected fills, floating surfaces and all four overlays in
  light and dark, served under a strict nonce CSP (header + meta tag) with a live
  violation counter and an inline-handler canary that must be blocked.
- New `/lab/csp` LiveView (not part of the static export): overlays under the
  same policy, re-rendered every 500ms, to show an open dialog survives patches.

## [0.5.0] - 2026-10-04

### Added

Seven components shadcn-svelte added since this package was set up, matching its
default ("vega") style. The composition components are styled by `data-slot` /
`data-variant` attributes like upstream (zero-specificity selectors, so a utility
class on the element always wins), and each has a docs page with Specs,
Accessibility, and SwiftUI sections.

- **Item** - `<.item>`, `<.item_group>`, `<.item_separator>`: a row with media
  (`icon` / `image`), title, description, actions, and optional header/footer;
  `variant="default|outline|muted"`, `size="default|sm|xs"`, `href`/`navigate`/
  `patch` turn the row into a link.
- **Attachment** - `<.attachment>`, `<.attachment_group>`, `<.attachment_action>`:
  a file or image tile with `state="idle|uploading|processing|error|done"` (dashed,
  shimmering, dimmed, or destructive-tinted), three sizes, horizontal/vertical
  orientation, labeled icon actions, and an optional full-tile `<:trigger>`.
- **Message** - `<.message>`, `<.message_group>`: a conversation turn with avatar,
  header, content, footer, and `align="start|end"`.
- **Bubble** - `<.bubble>`, `<.bubble_group>`: seven variants (default, secondary,
  muted, tinted, outline, ghost, destructive), alignment, edge reactions, and
  `as="button"` / `as="a"` for suggested replies.
- **Marker** - `<.marker>`: an inline transcript line (default, separator, border)
  with an icon slot, `status` (role=status), and `shimmer`. Also ships a `.shimmer`
  utility class (respects reduced motion).
- **Sonner** - a real toast system replacing the docs-only `showToast()` stub:
  `toast()` / `toast.success|info|warning|error|loading()` / `toast.promise()` /
  `toast.dismiss()` exported from `shadcn-daisyui.js`, with descriptions, action
  and cancel buttons, per-toast position, a collapsed stack that expands on hover or
  focus, pause-on-hover timers, swipe to dismiss, and the Alt+T hotkey. Render
  `<.toaster />` (options: `position`, `rich_colors`, `close_button`, `expand`,
  `duration`) once in the root layout; from a LiveView use
  `push_toast(socket, "Saved", type: :success, action: %{label: "Undo", event: "undo"})`
  (needs the new `ShadcnToaster` hook).
- **Range Calendar** - `<.range_calendar>`: an inline date-range calendar (1 or 2
  months) that binds to two form fields via `start_name` / `end_name` (ISO dates in
  hidden inputs that dispatch `input` + `change`) and emits a `range-change` event.
  New `ShadcnRangeCalendar` hook.


### Changed

- **Surface-color guidance now matches shadcn and the theme CSS.** The rules said
  `bg-base-100` was for "page and cards", but in `shadcn-dark` `--background`
  (oklch 0.145) is darker than `--card` / `--popover` (oklch 0.205), so apps
  following them painted card-level surfaces darker than cards. `usage-rules.md`
  and `usage-rules/styles-color.md` now give each surface one role: page
  `bg-base-100` / `bg-background`; cards and opaque fills inside a card `bg-card`;
  overlays (sheets, dialogs, popovers, dropdown/command content) `bg-popover` +
  `text-popover-foreground`; subtle insets `bg-base-200` / `bg-muted`. New rule: a
  sticky `<thead>` (or sticky footer bar) inside a card uses `bg-card`, since the
  table header has no fill of its own. The token → SwiftUI table gains `sdCard` and
  `sdPopover` rows, and the docs-site examples that used `bg-base-100` for cards
  and dialog mocks now use `bg-card` / `bg-popover`.
- **Every calendar is keyboard navigable.** `<.calendar>`, `<.date_picker>`,
  `<.date_range>`, and `<.range_calendar>` now use a single roving tab stop with
  Arrow keys (day/week), Home/End (week edges), and PageUp/PageDown (month; Shift
  for year), the view following focus across months; day cells get the 3px focus
  ring and the month buttons get `aria-label`s.
- **Deprecated: `<.toast_host>` and `showToast()`.** `toast_host/1` now renders a
  `<.toaster>` (keeping the `toast-host` id) and `showToast(variant)` calls
  `toast()`, so existing layouts and calls keep working; move to `<.toaster />` and
  `toast()`. The docs-site Toast page is now Sonner (`/docs/components/toast`
  redirects).
- **`.drawer-side` panels use the popover surface.** `.drawer-side > .menu` and
  `.drawer-side > :where(aside, nav, div)` now paint `--popover` /
  `--popover-foreground` (was `--background` / `--foreground`), matching
  `dialog.sheet`, since a drawer slides over content. A persistent app sidebar
  should use `<.sidebar_layout>`, which stays on the page surface.

## [0.4.0] - 2026-10-04

### Upgrading from 0.3

The theme-toggle transition guard is now scoped to theme swaps (see Changed), so
anything that sets `data-theme` directly will fade-flicker on light/dark swap.
Re-run `mix shadcn_daisyui.install` (idempotent) - it now wraps Phoenix 1.8's
stock theme script in the guard - or switch your toggle to `setTheme` from
`shadcn-daisyui.js`. A hand-written theme script needs the same wrap:

```js
const setTheme = (theme) => {
  document.documentElement.classList.add("theme-transition");
  // ... set or remove data-theme as before ...
  requestAnimationFrame(() =>
    requestAnimationFrame(() => document.documentElement.classList.remove("theme-transition"))
  );
};
```

### Added

- **`priv/tokens.json`** - a machine-readable single source of truth for the
  color tokens (name, light value, dark value, role group), mirroring the values
  in `priv/static/shadcn-daisyui.css`. Intended to power a Tokens reference page,
  per-component specs, and the Swift-package sync. An agreement test in the demo
  fails CI if the JSON and the CSS drift apart.
- **Validated docs catalog schema** - the docs-site component catalog is now
  built through a `Catalog.Spec` struct that enforces required fields and rejects
  unknown/typo'd keys, with a test suite (schema validation, sidebar-group
  coverage, render-every-component-page) that fails CI on drift.
- **Per-component Specs, Accessibility, and Native (SwiftUI) sections** across all
  77 components in the docs site. Specs render anatomy, token-expressed
  measurements, and the tokens a component consumes as live color swatches;
  Accessibility renders the keyboard map plus role/ARIA, focus, screen-reader,
  touch-target, and reduced-motion notes (grounded in each component's real markup
  and JS); Native shows the SwiftUI equivalent with an honest parity badge
  (`ios_status`). All three are schema-validated and exported to the AI markdown /
  `design-guidelines.md` bundle. Design metadata lives in per-group enrichment
  files (`catalog/enrichment/*.ex`) merged onto the base catalog by slug.
- **Tokens reference page** (`/docs/tokens`) - every color token grouped by role,
  shown as light/dark swatch pairs with OKLCH values, read from `priv/tokens.json`.
- **Visual polish:** labeled SVG anatomy diagrams (numbered to match the anatomy
  list) on Button, Input, and Card; rendered Do/Don't example pairs on Button,
  Input, and Dialog; and interactive "Replay" motion demos on the Motion
  guidelines page driven by the Web Animations API (so they survive the
  instant-theme transition guard). Do/Don't pairs are schema-validated and
  exported to the AI markdown.
- **`setTheme(theme)` export in `shadcn-daisyui.js`** - switches the active theme
  flicker-free by adding the `theme-transition` class, swapping `data-theme`, and
  dropping the class on the next frame. Wire it to your theme control (or the
  standard `phx:set-theme` event) instead of setting `data-theme` directly.
- **`<.select>` and `<.combobox>` are now form-bindable.** Pass `name` (and
  `value`) and the component emits a hidden `<input>` the JS hook keeps in sync
  (dispatching `input` + `change` so LiveView `phx-change` fires), so the
  shadcn-style dropdowns can back a real changeset field. A preselected `value` is
  reflected in the trigger on mount, so edit forms show the current selection. Also
  fixes the combobox check icon, which never toggled (it queried `svg`, but the
  mark is a `hero-check` span).

### Changed

- **Repository moved to the `infinity-home-services` GitHub organization.** All
  three repos (`shadcn_daisyui`, `shadcn_daisyui_swift`, `shadcn_daisyui_design`)
  now live under `github.com/infinity-home-services`. Updated the package
  `@source_url`, install snippets in the README and docs site, the Pages URL
  (`infinity-home-services.github.io/shadcn_daisyui`), and the cross-repo
  references in the "Sync design guidelines" CI workflow. GitHub redirects the old
  `N00nDay/*` URLs for reads, but pushes and the design-sync workflow require the
  new owner. (The `SYNC_TOKEN` secret must be reissued as a fine-grained PAT scoped
  to the new org's consumer repos.)
- **Docs-site navigation & component pages.** The catalog sidebar now groups
  components by function (Forms & inputs, Actions, Navigation, Overlays, Feedback
  & status, Data display, Layout), alphabetized within each group, and every
  component page splits its content into Usage and Design & specs tabs.
- **`usage-rules.md`: documented the `context-menu` and bottom-`dock` recipes**
  (previously shipped in the JS/demo but absent from the consuming-app rules), and
  clarified that the `ShadcnDataTable` JS hook is docs-demo only - apps build data
  tables with `<.table>` + LiveView events.
- **Layout guidelines: content-width rationale + a dense/data-entry-form
  exception.** `usage-rules/foundations-layout.md` now explains *why* prose and
  forms are width-capped (the readable measure, not the container) and sanctions a
  wider `max-w-2xl`-`max-w-4xl` two-column field grid for data-entry-heavy forms
  (service tickets, work orders) on medium/expanded screens, while keeping the
  single-column `max-w-md` default for short/sequential forms and all compact
  screens.
- **Theme-toggle transition guard is now scoped, not global.** The rule that
  zeroes out `transition-duration` previously applied to every element at all
  times, silently killing any consumer hover/focus/micro transitions. It now fires
  only while `<html>` carries the `theme-transition` class (added for the duration
  of a swap by `setTheme`), so the toggle stays flicker-free while ordinary
  transitions work again. Apps that switch the theme by setting `data-theme`
  directly should move to `setTheme` to keep the swap from fading.
- **`mix shadcn_daisyui.install` patches Phoenix's stock theme script.** For root
  layouts using Phoenix 1.8's inline `phx:set-theme` script, the installer now
  wraps its `setTheme` in the `theme-transition` guard (add the class, swap
  `data-theme`, remove it after the next frame) instead of leaving the layout
  untouched. Already-guarded scripts are left alone.
- **Form controls no longer hard-set `background-color: transparent`.** `.input`,
  `.textarea`, `.select`, and `.file-input` (plus the custom `<.select>` /
  `<.combobox>` triggers) now use `var(--input-background)`, which defaults to
  `var(--background)`, so fields stay legible on tinted surfaces (e.g. inside a
  `.modal-box`). Retint all fields by overriding `--input-background` (per app or
  per `[data-theme]`); a one-off `bg-*` utility still needs `!` since the base
  rule lives in `@layer utilities`.

## [0.3.0] - 2026-06-11

### Added

- **Design guidelines layer** - ten platform-portable guideline files under
  `usage-rules/` covering Foundations (platforms, accessibility & content,
  layout, spacing, navigation, interaction) and Styles (color usage, typography
  & icons, shape & elevation, motion). Each file pairs terse agent rules with
  reference tables in dual units (rem/px for web, pt for iOS/iPadOS), tagged
  `[web]`/`[ios]` where platform-specific. `usage-rules.md` gains a
  "Design guidelines" section inlining the load-bearing values and indexing the
  files; ExDoc groups them under Foundations/Styles.

### Changed

- **Theme toggle is now instant** (no color fade). Fading between light and dark
  inherently flickers: a fading background sweeps through the lightness of the
  text/borders in front of it, so they cross at a gray midpoint and briefly lose
  contrast (text vanishes, borders trail). No fade - however synchronized -
  avoids that, so the theme switches instantly instead (flicker-free, like
  Tailwind's and GitHub's sites). One CSS rule forces `transition-duration: 0` on
  every element except the components whose own enter/exit animations must stay
  (dialog, drawer, tooltip, carousel, skeleton, countdown). Replaces the earlier
  JS transition window and the synchronized-CSS-fade attempts, both of which
  hit this inherent crossover. Hover/focus color changes are instant too (the
  cost of doing it without a JS guard).
- Docs site now imports the theme CSS/JS straight from the package source
  instead of keeping copies that drift.

## [0.2.0] - 2026-06-11

### Added

- `usage-rules.md` (+ `usage-rules/forms.md`, `usage-rules/theming.md`) - design-system
  rules consuming apps sync into their `AGENTS.md`/`CLAUDE.md` via the `usage_rules` package.
- `ShadcnDaisyui.FormComponents` - `Phoenix.HTML.FormField`-aware `input`, `checkbox`,
  `switch`, `radio_group`, `textarea`, `native_select`, `field`, `error` with
  configurable error translation (`config :shadcn_daisyui, :translate_error, {Mod, :fun}`).
- `ShadcnDaisyui.CoreComponents` - drop-in replacement for Phoenix 1.8 generated
  core components (`input`, `button`, `error`, `header`, `table`, `list`, `icon`,
  `flash`, `flash_group`) styled by the theme; generators work unmodified.
- New function components: dialog/modal, dropdown_menu, tabs, tooltip, accordion,
  breadcrumb, pagination, avatar, progress, skeleton, sheet, drawer, command,
  popover, sidebar, toast/flash bridge.
- `mix shadcn_daisyui.gen.theme NAME` - generates a brand theme override file
  (`[data-theme="NAME"]` / `"NAME-dark"`) and wires it into `app.css`.
- `mix shadcn_daisyui.upgrade` - refresh copied assets for `--copy` installs.
- Package test suite (component render tests, form field tests, installer patcher tests).
- Docs site: `/llms.txt`, `/llms-full.txt`, `/docs/components/:slug.md` markdown
  endpoints and a Cmd+K search palette.
- `package.json` so esbuild resolves `import { Hooks } from "shadcn_daisyui"` from deps.

### Changed

- **Breaking:** `mix shadcn_daisyui.install` now defaults to importing CSS/JS from
  `deps/` (upgradable via `mix deps.update`) instead of copying into `assets/`.
  Use `--copy` for the old behavior; `mix shadcn_daisyui.upgrade` refreshes copies.
- Installer now patches `assets/js/app.js` (hook registration) and the root layout
  (`data-theme`) automatically - no manual steps for a standard Phoenix 1.8 app.

## [0.1.0] - 2026-06-10

### Added

- Initial release: daisyUI v5 theme that reproduces shadcn/ui (neutral OKLCH palette,
  light `shadcn` + dark `shadcn-dark` themes, shadcn metrics override layer).
- 26 Phoenix function components (`ShadcnDaisyui.Components`), including interactive
  calendar, date picker/range, combobox, select, OTP input, carousel, resizable.
- Vanilla-JS interactivity: `initShadcnDaisyui()` for dead views + LiveView `Hooks`.
- `mix shadcn_daisyui.install` - copies assets and patches `app.css`.
- Docs/demo site (`demo/`) with 77-component gallery, installation and theming guides,
  interactive theme creator; static export + GitHub Pages deploy.
