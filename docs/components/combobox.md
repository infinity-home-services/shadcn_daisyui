# Combobox

An input with a searchable, filterable list of options.

> Requires a JS hook: initialize with `initShadcnDaisyui()` (dead views) or the corresponding `Shadcn*` LiveView hook from `shadcn-daisyui.js`.

Form-bind with field={@form[:x]} (or name + value); phx-change fires on each pick, and the search box never triggers it. Add multiple for checkbox rows with counts and Clear (the faceted filter) - see Multi Select. Add create to let people add a value the list lacks: text no option label matches exactly (case and spaces ignored) shows a last Add "…" row (create_label, create_max default 80). Choosing it selects and posts the trimmed text; on_create also pushes %{"id" => id, "value" => text} so the app can save the option and re-render the slots. <:action icon phx-click> ends the list with a pinned row that runs an action instead of choosing a value (Manage labels opening a dialog) - see Multi Select.

## Usage guidance

Use when:

- Choosing one option from a long list (> ~10: users, tags, locations)
- Lists where typing-to-filter beats scrolling

Don't use for:

- Short lists - native select or radio-group is faster and more accessible
- Free text that merely suggests - use an input with a datalist pattern

Sizing: Trigger matches input metrics (h-9, text-sm); listbox is rounded-lg with shadow-sm.

Responsive: On compact, the option list should be generous (full-width, comfortable rows ≥ 44px).

iOS: A searchable list pushed or presented as a sheet - not a tiny inline dropdown.

## Specs

| Part | Description |
| --- | --- |
| Trigger | A button (aria-haspopup=listbox) showing the current value or placeholder; toggles the popover. |
| Search input | role=combobox with aria-autocomplete=list; filters the options as you type. |
| Listbox | role=listbox panel of role=option rows; the active row is highlighted with accent. |
| Empty state | Shown when the filter matches nothing (and no Add row is offered). |
| Add row (create) | Last role=option row, plus icon + create_label, shown when the search text matches no option label exactly; the only row when nothing matches. |

| Property | Value |
| --- | --- |
| Popover radius | var(--radius-md) |
| Option radius | var(--radius-sm) |
| Option padding | 0.375rem 0.5rem |
| Option font | 0.875rem |
| Elevation | ring-1 ring-foreground/10, shadow-md |
| Touch row | 2.75rem min on coarse pointers |

Tokens used: `popover`, `popover-foreground`, `accent`, `accent-foreground`, `muted-foreground`, `border-color`, `ring`

## Accessibility

| Keys | Action |
| --- | --- |
| Arrow Down | Move the active option down (wraps to the top) |
| Arrow Up | Move the active option up (wraps to the bottom) |
| Enter | Select the active option (or Add the typed text) and close the listbox |
| Esc | Close the listbox and return focus to the trigger |
| Type | Filter the options by substring |

Role / ARIA: Trigger is a button with aria-haspopup=listbox / aria-expanded / aria-controls. The search field is role=combobox; the list is role=listbox with role=option children carrying aria-selected.

Focus: Opening the popover moves focus into the search input and sets the active option; selecting or Esc returns focus to the trigger.

Screen reader: aria-activedescendant points at the highlighted option id so its label is announced without moving DOM focus; aria-selected marks the chosen value. The Add row is an option too, announced by its label (Add "Acme Mutual").

Touch target: Trigger is a full-height field; option rows grow to 44px on touch (coarse pointer). Pass full_width in sheets for a 44px trigger too.

Reduced motion: Popover toggles via a hidden class with no movement, so reduced-motion has nothing to suppress.

## Native (SwiftUI)

Parity: partial - some web features are not yet native.

```swift
Picker("Framework", selection: $value) {
    ForEach(options, id: \.self) { Text($0).tag($0) }
}
.pickerStyle(.menu)   // searchable menu → wrap a List in .searchable for the type-to-filter behavior
```

A plain Picker(.menu) covers selection; to match the type-to-filter combobox, present a searchable List in a popover/sheet instead.

## Default

HEEx:

```heex
<.combobox id="framework" placeholder="Select framework…">
  <:option value="Next.js">Next.js</:option>
  <:option value="SvelteKit">SvelteKit</:option>
  <:option value="Nuxt.js">Nuxt.js</:option>
  <:option value="Remix">Remix</:option>
  <:option value="Astro">Astro</:option>
  <:option value="Phoenix">Phoenix</:option>
</.combobox>
```

```html
<div data-combobox class="relative w-60">
  <button type="button" data-combobox-trigger class="btn btn-outline w-full justify-between font-normal">
    <span data-combobox-label class="text-muted-foreground">Select framework…</span>
    <span class="hero-chevron-up-down size-4 opacity-50" aria-hidden="true"></span>
  </button>
  <div data-combobox-panel popover="manual" class="popover-panel absolute z-50 mt-1 hidden w-full p-1">
    <input data-combobox-search class="input mb-1 w-full" placeholder="Search framework…" />
    <ul data-combobox-list class="max-h-52 overflow-auto">
      <li><button type="button" class="combo-item" data-value="Next.js"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Next.js</button></li>
      <li><button type="button" class="combo-item" data-value="SvelteKit"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> SvelteKit</button></li>
      <li><button type="button" class="combo-item" data-value="Nuxt.js"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Nuxt.js</button></li>
      <li><button type="button" class="combo-item" data-value="Remix"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Remix</button></li>
      <li><button type="button" class="combo-item" data-value="Astro"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Astro</button></li>
      <li><button type="button" class="combo-item" data-value="Phoenix"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> Phoenix</button></li>
    </ul>
    <p data-combobox-empty class="hidden p-2 text-center text-sm text-muted-foreground">No framework found.</p>
  </div>
</div>
```

## Creatable (add a value)

HEEx:

```heex
<.label for="insurer-trigger">Insurer</.label>
<.combobox
  id="insurer"
  field={@form[:insurer]}
  create
  on_create="add_insurer"
  placeholder="Select insurer…"
  search_placeholder="Search or add an insurer…"
>
  <:option :for={i <- @insurers} value={i}>{i}</:option>
</.combobox>
```

```html
<div class="grid gap-2">
  <label for="insurer-trigger" class="text-sm font-medium">Insurer</label>
  <div data-combobox data-create data-create-label="Add &quot;%{value}&quot;" data-create-max="80" class="relative w-60">
    <input type="hidden" name="insurer" value="" data-combobox-input />
    <button type="button" id="insurer-trigger" data-combobox-trigger class="btn btn-outline w-full justify-between font-normal">
      <span data-combobox-label class="text-muted-foreground">Select insurer…</span>
      <span class="hero-chevron-up-down size-4 opacity-50" aria-hidden="true"></span>
    </button>
    <div data-combobox-panel popover="manual" class="popover-panel absolute z-50 mt-1 hidden w-full p-1">
      <input data-combobox-search class="input mb-1 w-full" placeholder="Search or add an insurer…" autocomplete="off" maxlength="80" />
      <ul data-combobox-list class="max-h-60 overflow-auto">
        <li><button type="button" class="combo-item" data-value="Allstate"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> <span data-label>Allstate</span></button></li>
        <li><button type="button" class="combo-item" data-value="Liberty Mutual"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> <span data-label>Liberty Mutual</span></button></li>
        <li><button type="button" class="combo-item" data-value="Progressive"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> <span data-label>Progressive</span></button></li>
        <li><button type="button" class="combo-item" data-value="State Farm"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> <span data-label>State Farm</span></button></li>
        <li><button type="button" class="combo-item" data-value="USAA"><span class="hero-check size-4 opacity-0" aria-hidden="true"></span> <span data-label>USAA</span></button></li>
        <li class="hidden">
          <button type="button" class="combo-item" data-combobox-create>
            <span class="hero-plus size-4 shrink-0" aria-hidden="true"></span>
            <span data-create-text class="truncate"></span>
          </button>
        </li>
      </ul>
      <p data-combobox-empty class="hidden p-2 text-center text-sm text-muted-foreground">No insurer found.</p>
    </div>
  </div>
</div>
```
