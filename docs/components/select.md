# Select

Displays a list of options for the user to pick from, triggered by a button.

> Requires a JS hook: initialize with `initShadcnDaisyui()` (dead views) or the corresponding `Shadcn*` LiveView hook from `shadcn-daisyui.js`.

Form-bind with field={@form[:x]} (or name + value): a hidden input the hook keeps in sync dispatches input + change, so phx-change fires. multiple turns rows into checkboxes and posts a list - see Multi Select. The open list and the value survive LiveView patches.

## Specs

| Part | Description |
| --- | --- |
| Trigger | Outline button showing the current value and a chevron-down icon. |
| Panel | Popover listbox of option buttons positioned below the trigger. |
| Option | Each row (combo-item) with a check icon revealed on selection. |

| Property | Value |
| --- | --- |
| Trigger height | 2.25rem / 36px (btn h-9) |
| Trigger radius | var(--radius-md) |
| Panel radius | var(--radius-md) |
| Panel elevation | ring-1 ring-foreground/10, shadow-md |
| Option padding | 0.375rem block, 0.5rem inline |
| Option radius | var(--radius-sm) |

Tokens used: `popover`, `popover-foreground`, `border-color`, `accent`, `accent-foreground`, `muted-foreground`

## Accessibility

| Keys | Action |
| --- | --- |
| Enter / Space / Up / Down | Open the listbox from the trigger |
| Up / Down, Home / End | Move the active option |
| Enter / Space | Select the active option and close (multiple: toggle, stay open) |
| Esc | Close the listbox without changing the value |

Role / ARIA: The trigger is role=combobox (aria-haspopup=listbox, aria-expanded, aria-activedescendant) over a role=listbox of role=option rows with aria-selected, driven by the ShadcnSelect hook. Requires a unique id. Name it with a <label for> on the trigger (field binding uses the field id), aria-label or aria-labelledby.

Focus: Trigger shows the ring on focus; the active option is highlighted with the accent background.

Screen reader: For a fully announced native experience prefer native-select; this custom control trades native semantics for shadcn visuals.

Touch target: Trigger is 36px tall (desktop-fine); option rows grow to 44px on touch. Pass full_width for a 44px trigger in sheets and compact forms.

Reduced motion: Panel toggles visibility without a color fade under the theme.

## Native (SwiftUI)

Parity: native parity with the web component.

```swift
Picker("Fruit", selection: $fruit) {
    ForEach(fruits, id: \.self) { Text($0).tag($0) }
}
.pickerStyle(.menu)
```

A .menu Picker gives the same trigger-then-list behavior natively, with system-managed selection semantics.

## Props

| Name | Type | Default |
| --- | --- | --- |
| id | string (required) | - |
| field | Phoenix.HTML.FormField | nil |
| name / value | string / any (list when multiple) | nil |
| multiple | boolean | false |
| placeholder | string | "Select…" |
| full_width | boolean | false |
| disabled | boolean | false |
| :option value count | slot | - |

## Default

HEEx:

```heex
<.select id="fruit" placeholder="Select a fruit">
  <:option value="Apple">Apple</:option>
  <:option value="Banana">Banana</:option>
  <:option value="Blueberry">Blueberry</:option>
  <:option value="Grapes">Grapes</:option>
  <:option value="Pineapple">Pineapple</:option>
</.select>
```

```html
<div data-select class="relative w-60">
  <button type="button" data-select-trigger class="btn btn-outline w-full justify-between font-normal">
    <span data-select-label class="text-muted-foreground">Select a fruit</span>
    <span class="hero-chevron-down size-4 opacity-50" aria-hidden="true"></span>
  </button>
  <div data-select-panel popover="manual" class="popover-panel absolute z-50 mt-1 hidden w-full p-1">
    <button type="button" class="combo-item" data-select-item data-value="Apple"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Apple</button>
    <button type="button" class="combo-item" data-select-item data-value="Banana"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Banana</button>
    <button type="button" class="combo-item" data-select-item data-value="Blueberry"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Blueberry</button>
    <button type="button" class="combo-item" data-select-item data-value="Grapes"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Grapes</button>
    <button type="button" class="combo-item" data-select-item data-value="Pineapple"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Pineapple</button>
  </div>
</div>
```

## Multiple

HEEx:

```heex
<.select id="fruits" multiple placeholder="Select fruits" aria-label="Fruits">
  <:option value="Apple">Apple</:option>
  <:option value="Banana">Banana</:option>
  <:option value="Blueberry">Blueberry</:option>
  <:option value="Grapes">Grapes</:option>
</.select>
```

```html
<div id="fruits" data-select data-multiple data-placeholder="Select fruits" class="relative w-60">
  <button type="button" role="combobox" aria-haspopup="listbox" aria-expanded="false" aria-label="Fruits" class="btn btn-outline w-full justify-between font-normal" data-select-trigger>
    <span class="flex min-w-0 items-center gap-1 text-muted-foreground" data-select-label>Select fruits</span>
    <span class="hero-chevron-down size-4 shrink-0 opacity-50" aria-hidden="true"></span>
  </button>
  <div class="popover-panel absolute z-50 mt-1 hidden w-full p-1" popover="manual" data-select-panel>
    <div role="listbox" aria-multiselectable="true" class="max-h-72 overflow-auto" data-select-list>
      <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="Apple"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Apple</span></button>
      <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="Banana"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Banana</span></button>
      <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="Blueberry"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Blueberry</span></button>
      <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="Grapes"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Grapes</span></button>
    </div>
    <div class="-mx-1 mt-1 hidden border-t border-border px-1 pt-1" data-select-clear>
      <button type="button" class="combo-item justify-center" data-select-clear-btn>Clear</button>
    </div>
  </div>
</div>
```

## In a dialog

The open list floats above the page in the browser's top layer, so a dialog, a sheet or a scrolling card never cuts it off or scrolls to make room. It opens below the trigger, or above it when there's more room there, and follows the trigger as the dialog scrolls. Esc closes the list and leaves the dialog open.

HEEx:

```heex
<.dialog id="new-token">
  <:trigger><.button variant="outline">New token</.button></:trigger>
  <:title>New token</:title>
  <:description>Choose what the token may do and which boards it can reach.</:description>
  <.form for={@form} id="token-form" phx-submit="create" class="space-y-4 pt-2">
    <.input field={@form[:name]} label="Name" />
    <div class="space-y-2">
      <.label for={@form[:scopes].id}>What it may do</.label>
      <.select id="token-scopes" field={@form[:scopes]} multiple full_width placeholder="Choose permissions">
        <:option :for={{value, label} <- @scopes} value={value}>{label}</:option>
      </.select>
    </div>
    <div class="space-y-2">
      <.label for={@form[:boards].id}>Which boards</.label>
      <.select id="token-boards" field={@form[:boards]} multiple full_width placeholder="Choose boards">
        <:option :for={{value, label} <- @boards} value={value}>{label}</:option>
      </.select>
    </div>
  </.form>
  <:actions>
    <form method="dialog"><.button variant="outline">Cancel</.button></form>
    <.button type="submit" form="token-form">Create token</.button>
  </:actions>
</.dialog>
```

```html
<button class="btn btn-outline" commandfor="new_token" command="show-modal">New token</button>
<dialog id="new_token" class="modal">
  <div class="modal-box space-y-2">
    <h3 class="text-lg font-semibold">New token</h3>
    <p class="text-sm text-muted-foreground">Choose what the token may do and which boards it can reach.</p>
    <form id="token_form" class="space-y-4 pt-2">
      <label class="block space-y-2">
        <span class="text-sm font-medium">Name</span>
        <input type="text" name="token[name]" class="input w-full" />
      </label>
    <div class="space-y-2">
      <label for="token_scopes-trigger" class="text-sm font-medium">What it may do</label>
      <div id="token_scopes" data-select data-multiple data-full-width data-placeholder="Choose permissions" class="relative w-full">
        <input type="hidden" name="token[scopes]" value="" data-select-sentinel />
        <button type="button" id="token_scopes-trigger" role="combobox" aria-haspopup="listbox" aria-expanded="false" class="btn btn-outline w-full justify-between font-normal" data-select-trigger>
          <span class="flex min-w-0 items-center gap-1 text-muted-foreground" data-select-label>Choose permissions</span>
          <span class="hero-chevron-down size-4 shrink-0 opacity-50" aria-hidden="true"></span>
        </button>
        <div class="popover-panel absolute z-50 mt-1 hidden w-full p-1" popover="manual" data-select-panel>
          <div role="listbox" aria-multiselectable="true" class="max-h-72 overflow-auto" data-select-list>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="read"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Read jobs</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="write"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Create and edit jobs</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="invoices"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Read invoices</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="customers"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Read customers</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="webhooks"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Receive webhooks</span></button>
          </div>
          <div class="-mx-1 mt-1 hidden border-t border-border px-1 pt-1" data-select-clear>
            <button type="button" class="combo-item justify-center" data-select-clear-btn>Clear</button>
          </div>
        </div>
      </div>
    </div>

    <div class="space-y-2">
      <label for="token_boards-trigger" class="text-sm font-medium">Which boards</label>
      <div id="token_boards" data-select data-multiple data-full-width data-placeholder="Choose boards" class="relative w-full">
        <input type="hidden" name="token[boards]" value="" data-select-sentinel />
        <button type="button" id="token_boards-trigger" role="combobox" aria-haspopup="listbox" aria-expanded="false" class="btn btn-outline w-full justify-between font-normal" data-select-trigger>
          <span class="flex min-w-0 items-center gap-1 text-muted-foreground" data-select-label>Choose boards</span>
          <span class="hero-chevron-down size-4 shrink-0 opacity-50" aria-hidden="true"></span>
        </button>
        <div class="popover-panel absolute z-50 mt-1 hidden w-full p-1" popover="manual" data-select-panel>
          <div role="listbox" aria-multiselectable="true" class="max-h-72 overflow-auto" data-select-list>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="install"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Installs</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="service"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Service</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="sales"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Sales</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="warranty"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Warranty</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="inspections"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Inspections</span></button>
            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="commercial"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">Commercial</span></button>
          </div>
          <div class="-mx-1 mt-1 hidden border-t border-border px-1 pt-1" data-select-clear>
            <button type="button" class="combo-item justify-center" data-select-clear-btn>Clear</button>
          </div>
        </div>
      </div>
    </div>

    </form>
    <div class="modal-action">
      <div class="flex gap-3">
        <form method="dialog"><button class="btn btn-outline">Cancel</button></form>
        <button type="button" class="btn btn-primary">Create token</button>
      </div>
    </div>
  </div>
  <form method="dialog" class="modal-backdrop"><button>close</button></form>
</dialog>
```
