# shadcn_daisyui - color usage

How to *use* the semantic color tokens. The palette itself lives in the theme
(see `usage-rules/theming.md`); brands override tokens there, never in views.

## Rules

- Only semantic tokens, never literal colors. [web] No `bg-white`,
  `text-gray-500`, hex/oklch literals - use `bg-base-100`, `text-muted-foreground`,
  `btn-primary`, etc. [ios] Only the `ShadcnDaisyUI` Color tokens.
- One `primary` action per view region. Everything else steps down the emphasis
  ladder: primary → secondary → outline → ghost/link.
- `destructive`/`error` styling is only for irreversible actions and error
  states, always paired with a confirmation (see `foundations-interaction.md`).
  Never use it for emphasis.
- Status colors (`info`, `success`, `warning`, `error`) are the only non-neutral
  accents, and they always mean status - never decoration. Don't reach for raw
  green/yellow/red utilities.
- Each surface has one role, matching shadcn. Page: `bg-base-100` /
  `bg-background`. Cards, plus anything inside a card that needs an opaque
  fill (a sticky table header, a sticky footer bar): `bg-card`. Overlays
  (sheets, dialogs, popovers, dropdown and command content): `bg-popover` with
  `text-popover-foreground`. Subtle insets (wells, code blocks): `bg-muted`.
  Hover and selected rows/items: `bg-accent` (or `bg-muted`). Borders:
  `border-border`. Separation comes from 1px borders, not from color blocks.
- `bg-base-200` / `border-base-300` are aliases, not extra roles: base-200 is
  muted (shadcn's 0.269 in dark, so hover/selected fills show on cards and
  popovers) and base-300 is the border colour (translucent white/10% in dark).
  Never use `bg-base-300` as a fill - in dark mode it is a see-through hairline
  colour.
- `bg-base-100` is the page, never a card or overlay. The tokens only look the
  same in light mode; in dark mode `--background` is darker than `--card` and
  `--popover`, so a card-level surface painted `bg-base-100` reads as a hole.
- A sticky `<thead>` inside a card uses `bg-card`. shadcn's table header has no
  background of its own, so a sticky one needs an opaque fill that matches the
  card behind it (the same goes for a sticky footer bar in a card).
- A persistent app sidebar is page chrome (`bg-base-100`, as `<.sidebar_layout>`
  renders it). A drawer that slides over content is an overlay (`bg-popover`).
- A secondary chip's fill is `--chip-background` (`<.chip_row>`, stacked chips),
  not `--secondary`: `--secondary` is about 1.09:1 on a white page, so chips nearly
  disappear; `--chip-background` is about 1.26:1 in light (0.922) and `--secondary`
  in dark. Buttons and other badges keep `--secondary`. A brand overrides it like
  any bridge token, and keeps chip text at 4.5:1 on it. A stack's edges and front
  draw their 1px line from this fill, because in light mode it equals `--border-color`
  (an outline chip's stack uses `border-border`).
- Secondary text is `text-muted-foreground`; body text inherits the foreground.
  No other text colors except status and destructive.
- **Brand splash rule**: a brand recolors by overriding theme tokens in its own
  `[data-theme="<brand>"]` block (see `theming.md`) - never by inline brand
  colors in templates or views. If a brand color appears in markup, it's a bug.
- Dark mode comes from the tokens. [web] Use `dark:` only for genuinely
  asymmetric cases (e.g. inverted artwork); if you're writing `dark:bg-*` for a
  surface, you used the wrong token.

## Reference

### Emphasis ladder

| Level | Web | Use |
|---|---|---|
| Primary | `btn-primary` | the one main action |
| Secondary | `btn-secondary` | supporting actions |
| Outline | `btn-outline` | tertiary, low-commitment |
| Ghost / link | `btn-ghost`, `btn-link` | toolbar icons, inline nav |
| Destructive | `btn-error` | irreversible, always confirmed |

### Token roles

| Role | Web | Swift |
|---|---|---|
| Page | `bg-base-100`, `bg-background` | `sdBackground` |
| Card (and opaque fills inside one: sticky thead, sticky footer) | `bg-card` | `sdCard` |
| Overlay (sheet, dialog, popover, dropdown, command) | `bg-popover` + `text-popover-foreground` | `sdPopover` / `sdPopoverForeground` |
| Subtle inset | `bg-muted` (alias `bg-base-200`) | `sdMuted` |
| Hover / selected | `bg-accent`, `bg-muted` | `sdMuted` |
| Border | `border-border` (alias `border-base-300`) | `sdBorder` |
| Chip | automatic: `--chip-background` (`badge-secondary` on `.chip` only) | - |
| Form field fill | automatic: `--input-background` (light = transparent, dark = `input/30`) | - |
| Empty checkbox / radio border | automatic: `--control-border` (foreground 55% into background, 3:1 on page, card and muted; fields keep `--input`) | - |
| Outline button, active tab | automatic: `--outline-*`, `--tab-*` (light = `bg-background`, dark = `input/30` + `border-input`, same family as fields) | - |
| Body text | inherits foreground | `sdForeground` |
| Secondary text | `text-muted-foreground` | `sdMutedForeground` |
| Status | `alert-info/success/warning/error`, `text-warning`, … | `sdInfo/…` |

## iOS / SwiftUI notes

- Define the same semantic roles as the Swift package's Color tokens with
  light/dark variants; never `Color(red:green:blue:)` in views.
- Tint: set the app accent to `sdPrimary` once; don't tint individual controls
  except to step down emphasis (`.buttonStyle(.bordered)` ≈ outline).
