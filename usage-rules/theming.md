# shadcn_daisyui - theming rules

## Architecture

One self-contained CSS file (`priv/static/shadcn-daisyui.css`):

1. **Bridge vars** - real shadcn/ui OKLCH tokens (`--background`, `--primary`,
   `--muted-foreground`, `--border-color`, `--radius`, …) declared per theme block:
   `:root, [data-theme="shadcn"]` (light) and `[data-theme="shadcn-dark"], .dark`.
2. **daisyUI mapping** - daisyUI semantic vars (`--color-primary`, `--color-base-100`,
   `--radius-field`, …) point at the bridge vars, so every daisyUI class is themed.
3. **`@theme inline`** - exposes tokens as Tailwind utilities
   (`text-muted-foreground`, `bg-card`, `border-border`, `text-destructive`, …).
4. **Override layer** - `@layer utilities` rules re-stating shadcn metrics
   (h-9 controls, rounded-md, 3px focus ring, flat surfaces).

## Brand themes

A brand theme is two more `[data-theme]` blocks overriding bridge vars - nothing else.
Generate one with:

```bash
mix shadcn_daisyui.gen.theme acme --primary "oklch(0.55 0.2 250)" --radius 0.5rem
```

This writes `assets/css/themes/acme.css` with `[data-theme="acme"]` and
`[data-theme="acme-dark"]`, patches `app.css` (import + dark `@custom-variant`), and
tells you to set `data-theme="acme"` in the root layout.

Rules:

- Override only bridge vars (`--primary`, `--radius`, fonts, chart colors…). Never
  fork or edit the base CSS file.
- To tint form fields, override `--input-background` (light defaults to
  `transparent`, so fields take the card or muted surface under them, as in shadcn;
  dark to shadcn's `color-mix(in oklab, var(--input) 30%, transparent)`);
  it drives `.input`/`.select`/`.textarea`/`.file-input` and the custom
  `<.select>`/`<.combobox>` triggers together. A one-off `bg-*` utility on a single
  control still needs the `!` modifier (the base rule lives in `@layer utilities`).
- To tint chips, override `--chip-background` (light defaults to `oklch(0.922 0 0)`,
  a `*-dark` theme to its `--secondary`); it fills secondary chips only. Keep their
  text at 4.5:1 on it.
- To make what floats (menus, pickers, dialogs, sheets, toasts) stand out more
  or less, override `--overlay-edge`, its 1px ring (light defaults to the
  foreground at 10%, a `*-dark` theme to 22%), `--overlay-border`, the border of
  sheets, drawers and toasts (`--border-color` in light, the edge in dark), and
  `--overlay-lift`, a shadow under the ringed ones (none in light).
- To make cards stand out more or less, override `--card-edge`, a card's 1px ring
  (none in light; the foreground at 14% in a `*-dark` theme), `--card-edge-nested`,
  the ring of a card in a card or a dialog (none in light, `--border-color` in
  dark), and `--card-border`, the border of stats, a card-style empty state, the
  sign-in card and a phone's edge-to-edge cards (`--border-color` in light, the
  edge in dark).
- To tint tab rows, override `--tab-list-background` (light defaults to
  `oklch(0.922 0 0)`, a step darker than `--muted` so the white active tab stands
  out; a `*-dark` theme to its `--muted`, where the active tab has a border); it
  fills `.tabs-box` only (`<.tabs>`, `<.tab_nav>`, a list page's views). Keep the
  inactive tab text (`--tab-foreground`, foreground at 60%) at 4.5:1 on it.
- An empty checkbox or radio draws its border in `--control-border` (foreground
  55% into the background, in both modes), not the text field's `--input`: the
  box is nothing but its border, so it keeps 3:1 on the page, cards and muted
  rows. A brand theme inherits it; to tint it, override `--control-border` and
  keep 3:1 against `--background`, `--card` and `--muted`. Ticked boxes stay
  `--primary`.
- Outline buttons and tab triggers derive their light/dark fills (`--outline-*`,
  `--tab-*`) from the bridge vars and the theme name (`*-dark`); a brand theme
  doesn't restate them.
- The sign-in page's application name takes `--sign-in-accent` over its picture
  (`<.sign_in_page image>`): set it to the brand colour (`--sign-in-accent:
  var(--primary);`) in both blocks. Unset, the name stays neutral. To brand just
  the sign-in page in an app that runs the neutral theme, give the brand a scope
  of its own, e.g. `[data-brand="acme"]`, restating `--primary`,
  `--primary-foreground`, `--color-primary`, `--color-primary-content`, `--ring`,
  `--ring-shadow`, the radius scale and `--sign-in-accent`, and render
  `<.sign_in_page data-brand="acme">`.
- The app's icon (`<.app_shell>`'s `.app-shell-tile`, the mark over the sign-in
  form) takes `--app-icon` and `--app-icon-foreground`, falling back to the
  primary. A brand that wants its icon in the brand colour while the app runs
  the neutral theme sets them on `:root`. Sign in with Microsoft stays neutral
  (the theme's foreground and background) in every brand: never recolour it.
- Always provide BOTH light and dark blocks; unset vars inherit from the base theme.
- The dark `@custom-variant` in `app.css` must list every `*-dark` theme name.
- A brand shared by several apps belongs in one theme package they all depend on -
  do not re-derive its colors per app.

## Theme switching

- Switch themes with the package's `setTheme(theme)` helper
  (`import { setTheme } from "shadcn_daisyui"`), or wire it to the standard
  Phoenix theme event:
  `window.addEventListener("phx:set-theme", (e) => setTheme(e.target.dataset.phxTheme))`.
  Toggle buttons carry `data-phx-theme="shadcn"` / `"shadcn-dark"` (or brand
  equivalents); Phoenix 1.8's stock `light`/`dark` values are aliased and work too.
- `setTheme` flips `data-theme` on `<html>` inside the `theme-transition` guard
  (see below) so the swap is flicker-free. Setting `data-theme` directly skips the
  guard and the swap will fade-flicker.
- `color-scheme` is set by the theme blocks - don't set it separately.
- Never use `.dark` class toggling as the primary mechanism; it exists only so raw
  shadcn `dark:` utilities work.

## Theme toggle is instant - do not add a color fade

The theme switches **instantly** (no color fade). This is deliberate: fading
between light and dark inherently flickers - as a background fades it sweeps
through the lightness of the text/borders in front of it, so they meet at a gray
midpoint and briefly lose contrast (text vanishes, borders trail). There's no
way to *fade* colors between inverted themes without that muddy middle, so the
theme switches instantly (flicker-free, like Tailwind's and GitHub's sites).

The mechanism: while `<html>` carries the `theme-transition` class, one CSS rule
forces `transition-duration: 0` on everything except the components whose own
enter/exit animations must stay (dialog, drawer, tooltip, carousel, skeleton,
countdown). `setTheme` adds that class only for the duration of the swap, so
hover/focus/micro transitions stay live the rest of the time.

- NEVER add `transition-*`/`duration-*` to color the theme change "smoothly" - a
  partial fade reintroduces the flicker. Color transitions on theme toggle are
  intentionally off.
- Always switch themes through `setTheme` (directly or via `phx:set-theme`), never
  by setting `data-theme` / swapping stylesheets yourself - that bypasses the
  guard and the swap flickers.
