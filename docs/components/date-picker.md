# Date Picker

A popover calendar for picking a single date, bound to a form as an ISO date.

> Requires a JS hook: initialize with `initShadcnDaisyui()` (dead views) or the corresponding `Shadcn*` LiveView hook from `shadcn-daisyui.js`.

Bind it with field (or name + value): the hidden input carries an ISO date (YYYY-MM-DD), which an Ecto :date field casts, and every pick dispatches input + change, so phx-change fires. A bound picker has Clear in its popover, which posts "" (clearable={false} drops it). min / max disable the days outside them. The open popover and label survive LiveView patches; a changed server value wins. A date-change event with { value } bubbles from the root. In an edit form use Date Field (<.date_field>). For a form-bound range with preset ranges, see Date Range Picker (start_name / end_name, :preset slots). Esc closes either popover.

## Specs

| Part | Description |
| --- | --- |
| Trigger | An outline button (aria-haspopup=dialog) showing the formatted date or placeholder. |
| Popover | Panel containing the calendar grid. |
| Calendar | The same role=grid day picker; choosing a day fills the label and closes the popover. |

| Property | Value |
| --- | --- |
| Popover radius | var(--radius-md) |
| Day cell | 2rem x 2rem |
| Trigger | field height, var(--radius-md) |
| Border | 1px var(--border-color) |

Tokens used: `popover`, `popover-foreground`, `primary`, `primary-foreground`, `accent`, `muted-foreground`, `border-color`

## Accessibility

| Keys | Action |
| --- | --- |
| Tab | Move into the popover and across the calendar controls |
| Enter / Space | Pick the focused day (closes the popover) or step months via the nav buttons |
| Esc | Close the popover and return focus to the trigger |

Role / ARIA: Trigger is a button with aria-haspopup=dialog and aria-expanded; the popover holds the calendar role=grid described under Calendar.

Focus: Opening with the keyboard focuses the calendar; selecting a day, Esc or an outside click closes the popover and focus returns to the trigger. aria-expanded stays in sync, and the open state survives LiveView patches.

Screen reader: Trigger announces the current date; inside, day cells read their full localized date label.

Touch target: The trigger is a full field; the 32px day cells need extra padding to meet the touch minimum.

Reduced motion: The popover toggles a hidden class with no movement.

## Native (SwiftUI)

Parity: native parity with the web component.

```swift
DatePicker("Pick a date", selection: $date, displayedComponents: .date)
    .datePickerStyle(.compact)   // .graphical for an inline calendar
```

A compact DatePicker is the native trigger-plus-popover equivalent; switch to .graphical when you want the calendar always visible.

## Props

| Name | Type | Default |
| --- | --- | --- |
| id | string (required) | - |
| field | Phoenix.HTML.FormField | nil |
| name / value | string / Date \| ISO string | nil |
| min / max | Date \| ISO string | nil |
| clearable | boolean | true |
| placeholder | string | "Pick a date" |
| full_width | boolean | false |
| disabled | boolean | false |
| aria-label / aria-labelledby | string | nil |

## Single & range

HEEx:

```heex
<.date_picker id="date" placeholder="Pick a date" />
<.date_range id="range" placeholder="Pick a date range" />
```

```html
<div class="flex flex-col gap-4">
  <div class="space-y-2">
    <p class="text-sm text-muted-foreground">Date picker</p>
    <div data-datepicker class="relative w-64">
      <button type="button" data-datepicker-trigger class="btn btn-outline w-full justify-start gap-2 font-normal">
        <span class="hero-calendar size-4 opacity-70" aria-hidden="true"></span>
        <span data-datepicker-label class="truncate text-muted-foreground">Pick a date</span>
      </button>
      <div data-datepicker-panel popover="manual" class="popover-panel absolute z-50 mt-1 hidden p-3">
        <div data-calendar></div>
      </div>
    </div>
  </div>
  <div class="space-y-2">
    <p class="text-sm text-muted-foreground">Date range picker</p>
    <div data-daterange class="relative w-64">
      <button type="button" data-daterange-trigger class="btn btn-outline w-full justify-start gap-2 font-normal">
        <span class="hero-calendar size-4 opacity-70" aria-hidden="true"></span>
        <span data-daterange-label class="text-muted-foreground">Pick a date range</span>
      </button>
      <div data-daterange-panel popover="manual" class="popover-panel absolute z-50 mt-1 hidden p-3">
        <div data-calendar-range></div>
      </div>
    </div>
  </div>
</div>
```

## Form (full width, clearable)

HEEx:

```heex
<.form for={@form} id="task-form" phx-change="validate" class="w-full max-w-sm space-y-2">
  <.label for={@form[:due_on].id}>Due</.label>
  <.date_picker id="due-on" field={@form[:due_on]} min={Date.utc_today()} full_width />
</.form>
```

```html
<form class="w-full max-w-sm space-y-2">
  <label for="task_due_on" class="text-sm font-medium">Due</label>
  <div id="due-on" data-datepicker data-value="2026-10-14" data-full-width data-placeholder="Pick a date" class="relative w-full">
    <input type="hidden" name="task[due_on]" value="2026-10-14" data-datepicker-input />
    <button type="button" id="task_due_on" data-datepicker-trigger aria-haspopup="dialog" aria-expanded="false" class="btn btn-outline w-full justify-start gap-2 font-normal">
      <span class="hero-calendar size-4 opacity-70" aria-hidden="true"></span>
      <span data-datepicker-label class="truncate">October 14, 2026</span>
    </button>
    <div data-datepicker-panel popover="manual" role="dialog" aria-label="Pick a date" class="popover-panel absolute z-50 mt-1 hidden p-3">
      <div id="due-on-calendar" data-calendar></div>
      <div class="datepicker-footer" data-datepicker-footer>
        <button type="button" class="btn btn-ghost btn-sm" data-datepicker-clear>Clear</button>
      </div>
    </div>
  </div>
</form>
```
