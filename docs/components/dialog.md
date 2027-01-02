# Dialog

A modal window overlaid on the page.

It keeps a margin above and below it (16px on phones, 32px from sm). A tall one keeps its title, description and buttons on screen and scrolls only the body between them, like a sheet; menus and pickers in the body float above the dialog and follow their trigger as it scrolls. Open it from the browser when a button opens it (the :trigger slot or phx-click={show_modal(id)}, no round trip), and from the server when the server makes the decision (unsaved changes, a step that needs the server first): push_show_modal(socket, id) / push_hide_modal(socket, id) in an event handler, or show={@assign} with on_close (an event run when the person closes it, so the assign turns false again). Closing from the server doesn't run on_close.

## Usage guidance

Use when:

- A focused task that blocks the page until done (confirm, short form)
- Destructive confirmations that name the object

Don't use for:

- Long or multi-step flows - navigate to a page instead
- Content the user may want to keep visible alongside the page - use sheet

Sizing: The modal box is rounded-lg with shadow-sm and its own padding; forms inside follow the form rules (fields 16px apart).

Responsive: On compact screens prefer a bottom drawer for touch reach; dialogs that stay dialogs should be near-full-width.

iOS: .sheet for tasks (with detents), .alert only for short confirmations - never recreate web-style modals.

## Do / Don't

Do - Short, focused confirmation:

```html
<div class="w-64 rounded-lg border border-base-300 bg-popover p-5 text-left text-popover-foreground shadow-sm">
  <h3 class="text-base font-semibold">Delete file?</h3>
  <p class="py-2 text-sm text-muted-foreground">This can't be undone.</p>
  <div class="flex justify-end gap-2">
    <button class="btn btn-sm btn-outline">Cancel</button>
    <button class="btn btn-sm btn-error">Delete</button>
  </div>
</div>
```

Don't - A long form that belongs on a page:

```html
<div class="w-64 space-y-2 rounded-lg border border-base-300 bg-popover p-5 text-left text-popover-foreground shadow-sm">
  <h3 class="text-base font-semibold">New customer</h3>
  <input class="input input-sm w-full" placeholder="Name" />
  <input class="input input-sm w-full" placeholder="Address" />
  <input class="input input-sm w-full" placeholder="Phone" />
  <input class="input input-sm w-full" placeholder="Email" />
  <input class="input input-sm w-full" placeholder="Notes" />
</div>
```

## Specs

| Part | Description |
| --- | --- |
| Trigger | The control that opens the dialog (calls id.showModal()). |
| Backdrop | Dimmed overlay behind the box; clicking it closes via the dialog form. |
| Modal box | Centered surface - rounded-lg, shadow-sm, its own padding. |
| Title / Description | Heading and supporting text at the top of the box; stays put. |
| Body | Everything between the header and the buttons; the only part that scrolls. A 1px line shows while content is under the header or the buttons. |
| Actions | Trailing button row at the bottom of the box; stays put. Cancel uses method="dialog". |

| Property | Value |
| --- | --- |
| Box radius | var(--radius-lg) |
| Elevation | shadow-sm (flat by design) |
| Max width | near-full-width on compact; the component caps it otherwise |
| Max height | 100dvh - 2rem on phones, 100dvh - 4rem from sm: never touches the window's top or bottom |
| Backdrop | dimmed scrim; enter/exit animation is preserved |

Tokens used: `popover`, `popover-foreground`, `background`, `border-color`, `muted-foreground`

## Accessibility

| Keys | Action |
| --- | --- |
| Esc | Close the dialog (native) |
| Tab / Shift+Tab | Cycle focus within the dialog only (focus is trapped) |
| Enter | Activate the focused action |

Role / ARIA: Native <dialog> opened with showModal() - the browser provides the modal role, focus trap, and inert background.

Focus: Focus moves into the dialog on open and returns to the trigger on close; the 3px ring applies to controls inside.

Screen reader: Announced as a modal dialog; give it an accessible name via the <:title> (aria-labelledby).

Touch target: Action buttons keep the 44pt touch minimum; on compact prefer a bottom drawer for reach.

Reduced motion: The open/close animation is exempt from the instant-theme rule; honor prefers-reduced-motion to skip it.

## Native (SwiftUI)

Parity: partial - some web features are not yet native.

```swift
.sheet(isPresented: $isPresented) {        // tasks / short forms
    ConfirmView()
        .presentationDetents([.medium, .large])
}
// short confirmations only:
.alert("Are you sure?", isPresented: $confirm) { … }
```

iOS has no web-style modal - use .sheet (with detents) for tasks and .alert for short confirmations.

## Default

HEEx:

```heex
<.dialog id="confirm">
  <:trigger><.button>Open dialog</.button></:trigger>
  <:title>Are you absolutely sure?</:title>
  <:description>
    This action cannot be undone. This will permanently delete your account.
  </:description>
  <:actions>
    <form method="dialog"><.button variant="outline">Cancel</.button></form>
    <.button variant="destructive" phx-click="delete">Delete</.button>
  </:actions>
</.dialog>
```

```html
<button class="btn btn-primary" commandfor="dialog_demo" command="show-modal">Open dialog</button>
<dialog id="dialog_demo" class="modal">
  <div class="modal-box dialog-box">
    <div class="dialog-header space-y-2">
      <h3 class="text-lg font-semibold">Are you absolutely sure?</h3>
      <p class="text-sm text-muted-foreground">
        This action cannot be undone. This will permanently delete your account.
      </p>
    </div>
    <div class="modal-action dialog-footer">
      <form method="dialog" class="flex gap-3">
        <button class="btn btn-outline">Cancel</button>
        <button class="btn btn-error">Delete</button>
      </form>
    </div>
  </div>
  <form method="dialog" class="modal-backdrop"><button>close</button></form>
</dialog>
```

## Scrollable content

HEEx:

```heex
<%!-- a long body scrolls between the header and the buttons, which stay put --%>
<.dialog id="manage-labels">
  <:trigger><.button variant="outline">Manage labels</.button></:trigger>
  <:title>Manage labels</:title>
  <:description>Rename or remove the labels people pick on a task.</:description>
  <.table_card id="labels" rows={@labels} grid="grid-cols-[minmax(0,1fr)_2rem]">
    <:col :let={l} label="Label">{l.name}</:col>
    <:col :let={l}>
      <.dropdown_menu
        id={"label-#{l.id}-menu"}
        trigger_class="btn btn-ghost btn-square btn-sm"
        chevron={false}
        aria-label={"Actions for #{l.name}"}
        align="end"
        close_on_select
      >
        <:trigger><.icon name="hero-ellipsis-horizontal" class="size-4" /></:trigger>
        <:item phx-click="rename_label" phx-value-id={l.id}>Rename</:item>
        <:item phx-click="remove_label" phx-value-id={l.id} variant="destructive"
          confirm={"Remove the #{l.name} label?"}>Remove</:item>
      </.dropdown_menu>
    </:col>
  </.table_card>
  <:actions>
    <.button phx-click={hide_modal("manage-labels")}>Done</.button>
  </:actions>
</.dialog>
```

```html
<span phx-click="[[&quot;dispatch&quot;,{&quot;to&quot;:&quot;#manage-labels&quot;,&quot;event&quot;:&quot;shadcn:show-modal&quot;}]]">
  <button class="btn btn-outline">
    Manage labels
  </button>
</span>
<dialog id="manage-labels" class="modal">
  <div class="modal-box dialog-box">
    <div class="dialog-header space-y-2">
      <h3 class="text-lg font-semibold">Manage labels</h3>
      <p class="text-sm text-muted-foreground">
        Rename or remove the labels people pick on a task.
      </p>
    </div>
    <div class="dialog-body">
      <div class="space-y-2">
        <section id="labels" class="card table-card" data-layout="grid">
          <div role="table" class="table-card-table">
            <div role="rowgroup">
              <div role="row" class="table-card-row table-card-head grid-cols-[minmax(0,1fr)_2rem]">
                <div role="columnheader" class="table-card-cell">
                  Label
                </div>
                <div role="columnheader" class="table-card-cell" data-align="right">
                </div>
              </div>
            </div>
            <div role="rowgroup">
              <div id="label-1" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Bug
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-1-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Bug">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Bug label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-2" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Feature
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-2-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Feature">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Feature label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-3" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Design
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-3-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Design">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Design label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-4" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Docs
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-4-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Docs">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Docs label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-5" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Billing
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-5-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Billing">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Billing label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-6" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Urgent
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-6-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Urgent">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Urgent label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-7" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Blocked
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-7-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Blocked">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Blocked label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-8" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Follow-up
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-8-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Follow-up">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Follow-up label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-9" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Question
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-9-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Question">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Question label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-10" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Duplicate
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-10-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Duplicate">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Duplicate label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-11" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Install
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-11-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Install">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Install label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-12" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Service
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-12-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Service">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Service label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-13" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Warranty
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-13-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Warranty">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Warranty label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-14" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Inspection
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-14-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Inspection">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Inspection label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-15" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Commercial
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-15-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Commercial">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Commercial label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-16" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Residential
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-16-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Residential">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Residential label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-17" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Parts
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-17-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Parts">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Parts label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-18" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Callback
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-18-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Callback">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Callback label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-19" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Estimate
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-19-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Estimate">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Estimate label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-20" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Permit
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-20-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Permit">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Permit label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-21" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Training
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-21-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Training">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Training label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-22" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Safety
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-22-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Safety">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Safety label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-23" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Fleet
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-23-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Fleet">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Fleet label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
              <div id="label-24" role="row" class="table-card-row grid-cols-[minmax(0,1fr)_2rem]">
                <div role="cell" class="table-card-cell">
                  Payroll
                </div>
                <div role="cell" class="table-card-cell" data-align="right">
                  <div class="dropdown dropdown-end" data-close-on-select id="label-24-menu">
                    <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Payroll">
                      <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
                    </div>
                    <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                      <li>
                        <a>
                          Rename
                        </a>
                      </li>
                      <li>
                        <a class="text-destructive" data-variant="destructive" data-confirm="Remove the Payroll label?">
                          Remove
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>
      </div>
    </div>
    <div class="modal-action dialog-footer">
      <div class="flex gap-3">
        <button class="btn btn-primary" phx-click="[[&quot;dispatch&quot;,{&quot;to&quot;:&quot;#manage-labels&quot;,&quot;event&quot;:&quot;shadcn:hide-modal&quot;}]]">
          Done
        </button>
      </div>
    </div>
  </div>
  <form method="dialog" class="modal-backdrop"><button>close</button></form>
  <div id="manage-labels-toasts" data-toast-host phx-update="ignore"></div>
</dialog>
```

## Open from the server

HEEx:

```heex
<%!-- a decision the server makes: unsaved changes ask first --%>
def handle_event("cancel", _params, socket) do
  if socket.assigns.dirty?,
    do: {:noreply, push_show_modal(socket, "discard")},
    else: {:noreply, push_navigate(socket, to: ~p"/orders")}
end

<.dialog id="discard">
  <:title>Discard your changes?</:title>
  <:description>Your edits to #1042 haven't been saved.</:description>
  <:actions>
    <.button variant="outline" phx-click={hide_modal("discard")}>Keep editing</.button>
    <.button variant="destructive" phx-click="discard">Discard</.button>
  </:actions>
</.dialog>

<%!-- or open while an assign is true; on_close turns it back off --%>
<.dialog id="delete-order" show={@confirm?} on_close="keep_editing">…</.dialog>

def handle_event("keep_editing", _params, socket), do: {:noreply, assign(socket, confirm?: false)}
```

```html
<button class="btn btn-outline" phx-click="[[&quot;dispatch&quot;,{&quot;to&quot;:&quot;#discard&quot;,&quot;event&quot;:&quot;shadcn:show-modal&quot;}]]">
  Cancel
</button>
<dialog id="discard" class="modal">
  <button type="button" hidden tabindex="-1" aria-hidden="true" data-on-close phx-click="keep_editing"></button>
  <div class="modal-box dialog-box">
    <div class="dialog-header space-y-2">
      <h3 class="text-lg font-semibold">Discard your changes?</h3>
      <p class="text-sm text-muted-foreground">
        Your edits to #1042 haven't been saved.
      </p>
    </div>
    <div class="modal-action dialog-footer">
      <div class="flex gap-3">
        <button class="btn btn-outline" phx-click="[[&quot;dispatch&quot;,{&quot;to&quot;:&quot;#discard&quot;,&quot;event&quot;:&quot;shadcn:hide-modal&quot;}]]">
          Keep editing
        </button>
        <button class="btn btn-error" phx-click="discard">
          Discard
        </button>
      </div>
    </div>
  </div>
  <form method="dialog" class="modal-backdrop"><button>close</button></form>
  <div id="discard-toasts" data-toast-host phx-update="ignore"></div>
</dialog>
```
