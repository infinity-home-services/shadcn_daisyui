# Date Field

A labelled date picker bound to a form field: the label above, the picker full width with Clear, the field's errors under it.

> Requires a JS hook: initialize with `initShadcnDaisyui()` (dead views) or the corresponding `Shadcn*` LiveView hook from `shadcn-daisyui.js`.

Posts an ISO YYYY-MM-DD, which an Ecto :date field casts; Clear posts "". Days outside min / max show but can't be picked. Errors show under the picker once the field was used or the form submitted (Phoenix's used_input?/1), translated like <.input>'s. The label points at the picker's trigger (the field's id), so clicking it opens the picker and screen readers name it. A changed server value wins (a reset after save). Needs the ShadcnDatePicker hook. The record page on the dev server (`/lab/data-table/:id`) has one for the delivery date.

## Usage guidance

Use when:

- A date in a form backed by a changeset (a due date, a delivery date, a start date)
- A date people may leave blank or take back - Clear posts an empty value

Don't use for:

- A date outside a form (a filter, a toolbar) - use <.date_picker> with aria-label
- A range (from / to) - use <.date_range> with start_name / end_name
- A birth date or other far-off year - a native <input type="date"> types faster

Sizing: A column: text-sm medium label, 8px, the full-width h-9 picker (44px on touch), then any error. Fields 16px apart, like the rest of the form.

Responsive: Full width of its column; beside a time field in a grid that stacks on phones (grid gap-4 sm:grid-cols-2).

iOS: DatePicker("Due", selection:, displayedComponents: .date) in a Form row.

## Specs

| Part | Description |
| --- | --- |
| Label | label for the trigger: text-sm, 500. |
| Picker | <.date_picker full_width>: trigger, calendar popover with Clear, hidden input. |
| Error | <.error> per message, under the picker. |

| Property | Value |
| --- | --- |
| Gap | 0.5rem between label, picker and error |
| Trigger | full width, 2.25rem (2.75rem on touch), var(--radius-md) |
| Clear | btn-ghost btn-sm, end-aligned under a 1px line |

Tokens used: `foreground`, `input`, `border-color`, `popover`, `primary`, `accent`, `destructive`, `ring`

## Accessibility

| Keys | Action |
| --- | --- |
| Enter / Space | Open the picker; focus moves to the selected day |
| Arrows | Previous / next day or week |
| PageUp / PageDown | Previous / next month (Shift: year) |
| Enter | Pick the day, close, and return focus to the trigger |
| Esc | Close and return focus to the trigger |

Role / ARIA: A label for the trigger button (aria-haspopup=dialog); the popover is role=dialog with a role=grid month and a Clear button. Days outside min / max are aria-disabled. An invalid field marks the trigger aria-invalid.

Focus: The 3px ring on the trigger; the field's error doesn't take focus.

Screen reader: The trigger reads the label and the date ("Due, October 14, 2026"), or "Not set"; the error text follows it.

Touch target: The trigger is 44px tall on touch.

Reduced motion: The popover toggles without movement.

## Native (SwiftUI)

Parity: partial - some web features are not yet native.

```swift
Form {
    DatePicker("Due", selection: $due, in: Date.now..., displayedComponents: .date)
}
```

A DatePicker row in a Form is the native labelled date field; an optional date is a Toggle beside it (SwiftUI has no clear button).

## Props

| Name | Type | Default |
| --- | --- | --- |
| id | string (required) | - |
| field | Phoenix.HTML.FormField (required) | - |
| label | string (required) | - |
| min / max | Date \| ISO string | nil |
| clearable | boolean | true |
| placeholder | string | "Not set" |
| disabled | boolean | false |
| class | any | nil |

## Bound to a form field

HEEx:

```heex
<%!-- @form = to_form(%{"due_on" => "2026-10-14"}, as: :task) --%>
<.form for={@form} id="task-form" phx-change="validate">
  <.date_field id="due-on" field={@form[:due_on]} label="Due" />
</.form>
```

```html
<div class="w-full max-w-xs">
  <div class="date-field">
    <label for="task_due_on" class="date-field-label">Due</label>
    <div id="due-on" data-datepicker data-value="2026-10-14" data-full-width data-placeholder="Not set" class="relative w-full">
      <input type="hidden" name="task[due_on]" value="2026-10-14" data-datepicker-input>
      <button type="button" id="task_due_on" data-datepicker-trigger aria-haspopup="dialog" aria-expanded="false" class="btn btn-outline w-full justify-start gap-2 font-normal">
        <span class="size-4 opacity-70 hero-calendar" aria-hidden="true"></span>
        <span data-datepicker-label class="truncate">
          October 14, 2026
        </span>
      </button>
      <div data-datepicker-panel popover="manual" role="dialog" aria-label="Not set" class="popover-panel absolute z-50 mt-1 hidden p-3">
        <div id="due-on-calendar" phx-update="ignore" data-calendar></div>
        <div class="datepicker-footer" data-datepicker-footer>
          <button type="button" class="btn btn-ghost btn-sm" data-datepicker-clear>Clear</button>
        </div>
      </div>
    </div>
  </div>
</div>
```

## With a time field and an error

HEEx:

```heex
<.form for={@form} id="visit-form" phx-change="validate">
  <div class="grid gap-4 sm:grid-cols-2">
    <.date_field id="visit-on" field={@form[:on]} label="Date" min={Date.utc_today()} />
    <.time_field id="visit-at" field={@form[:at]} label="Time" />
  </div>
</.form>
```

```html
<div class="grid w-full max-w-md gap-4 sm:grid-cols-2">
  <div class="date-field">
    <label for="visit_on" class="date-field-label">Date</label>
    <div id="visit-on" data-datepicker data-full-width data-placeholder="Not set" class="relative w-full">
      <input type="hidden" name="visit[on]" value="" data-datepicker-input>
      <button type="button" id="visit_on" data-datepicker-trigger aria-haspopup="dialog" aria-expanded="false" aria-invalid="true" class="btn btn-outline w-full justify-start gap-2 font-normal">
        <span class="size-4 opacity-70 hero-calendar" aria-hidden="true"></span>
        <span data-datepicker-label class="truncate text-muted-foreground">
          Not set
        </span>
      </button>
      <div data-datepicker-panel popover="manual" role="dialog" aria-label="Not set" class="popover-panel absolute z-50 mt-1 hidden p-3">
        <div id="visit-on-calendar" phx-update="ignore" data-calendar></div>
        <div class="datepicker-footer" data-datepicker-footer hidden>
          <button type="button" class="btn btn-ghost btn-sm" data-datepicker-clear>Clear</button>
        </div>
      </div>
    </div>
    <p class="mt-1.5 flex items-center gap-1.5 text-sm text-error">
      <span class="hero-exclamation-circle size-4 shrink-0" aria-hidden="true"></span>
      can&#39;t be blank
    </p>
  </div>
  <div class="time-field">
    <label for="visit_at" class="time-field-label">Time</label>
    <div id="visit-at" data-timepicker data-value="09:00" data-hour-cycle="12" data-full-width data-placeholder="Not set" class="relative w-full">
      <input type="hidden" name="visit[at]" value="09:00" data-timepicker-input>
      <button type="button" id="visit_at" data-timepicker-trigger aria-haspopup="dialog" aria-expanded="false" class="btn btn-outline w-full justify-start gap-2 font-normal">
        <span class="hero-clock size-4 opacity-70" aria-hidden="true"></span>
        <span data-timepicker-label class="truncate">
          9:00 AM
        </span>
      </button>
      <div data-timepicker-panel popover="manual" role="dialog" aria-label="Not set" class="popover-panel absolute z-50 mt-1 hidden p-1">
        <div class="time-columns">
          <div role="listbox" aria-label="Hours" class="time-col" data-time-col="h">
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="12">
              12
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="1">
              1
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="2">
              2
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="3">
              3
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="4">
              4
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="5">
              5
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="6">
              6
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="7">
              7
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="8">
              8
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="true" class="time-option" data-value="9">
              9
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="10">
              10
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="11">
              11
            </button>
          </div>
          <div role="listbox" aria-label="Minutes" class="time-col" data-time-col="m">
            <button type="button" role="option" tabindex="-1" aria-selected="true" class="time-option" data-value="0">
              00
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="15">
              15
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="30">
              30
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="45">
              45
            </button>
          </div>
          <div role="listbox" aria-label="AM/PM" class="time-col" data-time-col="p">
            <button type="button" role="option" tabindex="-1" aria-selected="true" class="time-option" data-value="AM">
              AM
            </button>
            <button type="button" role="option" tabindex="-1" aria-selected="false" class="time-option" data-value="PM">
              PM
            </button>
          </div>
        </div>
      </div>
    </div>
  </div>
</div>
```
