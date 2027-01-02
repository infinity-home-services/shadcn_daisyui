# shadcn_daisyui - motion

Three durations, standard easing, opacity/transform only (plus one sanctioned
row reveal). Motion confirms an action or orients a transition - it never
decorates.

## Rules

- Three durations, by surface size:
  - **150ms** - micro state changes (color, background, border, shadow on
    hover/active).
  - **~180ms** - small surfaces entering/leaving (popovers, tooltips, command
    palette): opacity + slight transform.
  - **300ms** - large surfaces (sheets, drawers): translate + backdrop fade.
    A bottom drawer under a finger has no duration: it follows 1:1, and let go
    it finishes at the flick's own speed (120-300ms).
- Easing: `ease` / `ease-out`. No bounces, springs with overshoot, or custom
  cubic-beziers. **One exception, the phone dock's highlight**: it follows a
  finger and slides to the next button on a light spring (about 400ms, a 2-3%
  overshoot), as a native tab bar does; it jumps under reduced motion. A page that takes a
  place in the dock slides in beside the others (380ms, no overshoot). [web]
  `<.app_shell>` has it built in. [ios] The system `TabView`.
- Animate only `opacity` and `transform`/`translate` - never layout properties
  (width, height, top/left, margin) and never color *transitions* on theme
  switch. **One exception, the collapsing-row reveal** (next rule).
- **Rows that appear and disappear in the page flow** - an active filter chip
  row, an inline alert, a bulk-action bar, optional fields behind "More
  options" - may slide open and closed: `grid-template-rows` 0fr ↔ 1fr plus
  opacity, **~180ms ease-out**, no transition under reduced motion. This is
  what the accordion / collapse already does. [web] Use `<.reveal open={…}>`
  (or the `.reveal` / `.reveal-track` recipe, toggled by `data-open`); never
  hand-animate `height` / `max-height`. Keep spacing inside the reveal, not on
  the parent (a `gap` stays when the row is closed). Not for floating content
  (popovers fade/scale), whole sections, or content appearing on page load.
  Keep the row's content rendered and let `open` drive the reveal: content
  removed with `:if` in the same patch vanishes and the row snaps shut. If it
  must go, hold it with a `phx-remove` `JS.transition(…, time: 180)` so the
  row collapses around it.
- **Chips in a `<.chip_row>`** scale and fade in and out (`scale` 0.9 ↔ 1 +
  opacity, 150ms ease-out) and the chips after them slide (FLIP on
  `translate`); the hook does it, instant under reduced motion. Opening a
  reveal while its first chip scales in, and closing it while its last chip
  scales out, run together as one motion. Give every chip a `value` so a
  patch removes that chip, not the last one.
- **A stacked chip's values** slide out of the stack into the row and back
  (`translate` + `scale` 0.9 ↔ 1 + opacity, 180ms ease-out); the card edges tuck in
  and the chips after it slide over (FLIP on `translate`, as for any chip). The
  stack's face and × don't move. Hover waits about 120ms, so a pointer crossing the
  row doesn't make it ripple, and it closes about 150ms after the pointer leaves.
  Instant under reduced motion, and nothing is lost when it is.
- Theme switching is **instant by design** (no fade - fading light↔dark passes
  text through a grey crossover). [web] The theme CSS only zeroes out
  `transition-duration` while `<html>` carries the `theme-transition` class, so
  the swap itself never fades while hover/focus/micro transitions stay live the
  rest of the time. **Toggle the theme through the package's `setTheme(theme)`
  helper** (`shadcn-daisyui.js`) - it adds the class, flips `data-theme`, and
  drops it on the next frame. Setting `data-theme` directly skips the guard and
  the swap will fade-flicker.
- No entrance animations for page content - content appears immediately.
  Skeletons cover loading; don't add fade-ins on top.
- Respect reduced motion: [web] gate any added animation behind
  `prefers-reduced-motion`; [ios] check `accessibilityReduceMotion`. The themed
  components already comply.

## Reference

| Tier | Duration | Easing | Properties | Examples |
|---|---|---|---|---|
| micro | 150ms | ease | color, bg, border, shadow | button hover/active |
| small surface | 180ms | ease | opacity, transform | popover, tooltip, ⌘K palette |
| large surface | 300ms | ease | translate, backdrop | sheet, drawer |
| dock highlight | ~400ms | spring | translate, scale, its own width | `<.app_shell>`'s dock on phones |
| chip in/out | 150ms | ease-out | scale, opacity, translate (neighbours) | `<.chip_row>` chips |
| chips unstack | 180ms | ease-out | translate, scale, opacity | a stacked chip's values leaving and rejoining it |
| row reveal | 180ms | ease-out | grid-template-rows, opacity | filter chip row, inline alert, accordion, trace detail |
| theme switch | 0ms | - | - | instant by design |

## iOS / SwiftUI notes

- The Swift package's `Motion` presets mirror the tiers: `.micro` (0.15s),
  `.surface` (0.18s), `.sheet` (0.30s) as `Animation.easeOut` curves.
- Prefer system presentation animations for sheets/covers - they're already in
  the right range; don't restyle them.
- Default SwiftUI implicit animations are acceptable for micro states; avoid
  `spring(response:dampingFraction:)` with visible overshoot.
- Row reveal: insert/remove the row inside `withAnimation(.surface)` with
  `.transition(.opacity.combined(with: .move(edge: .top)))` on a clipped
  container; drop the move under `accessibilityReduceMotion`.
