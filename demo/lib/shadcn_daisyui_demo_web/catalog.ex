defmodule ShadcnDaisyuiDemoWeb.Catalog do
  @moduledoc """
  The component catalog that drives the docs site.

  Every entry is a component page: a `slug`, `title`, one-line `description`, an
  optional `notes` string (usage/props hints), and a list of `examples`. Each
  example carries a single raw HTML string that is rendered both as a live
  preview and as an escaped code block (see `DocsComponents.preview_code/1`),
  and optionally `about`: short paragraphs above it (`code` in backticks).

  Heroicons are written as `<span class="hero-name ..." aria-hidden="true">` - that is exactly what
  the `<.icon>` helper expands to, so the code shown is real, copy-pasteable
  markup that works with nothing but the theme + heroicons plugin.

  Every entry is built through `ShadcnDaisyuiDemoWeb.Catalog.Spec.new!/1`, which
  validates required fields and rejects unknown/typo'd keys - so a malformed edit
  fails loudly (named by slug) rather than rendering a broken page.
  """

  alias ShadcnDaisyuiDemoWeb.Catalog.ChartPages
  alias ShadcnDaisyuiDemoWeb.Catalog.ChatPages
  alias ShadcnDaisyuiDemoWeb.Catalog.Composition
  alias ShadcnDaisyuiDemoWeb.Catalog.DataPages
  alias ShadcnDaisyuiDemoWeb.Catalog.CodeBlockPage
  alias ShadcnDaisyuiDemoWeb.Catalog.CommandMenuPage
  alias ShadcnDaisyuiDemoWeb.Catalog.Pickers
  alias ShadcnDaisyuiDemoWeb.Catalog.Overflow
  alias ShadcnDaisyuiDemoWeb.Catalog.Overlays
  alias ShadcnDaisyuiDemoWeb.Catalog.Enrichment
  alias ShadcnDaisyuiDemoWeb.Catalog.Spec

  # Functional groups (what the component is FOR), not provenance. Slugs may be
  # listed in any order - `groups/0` sorts each group alphabetically by title.
  @groups [
    %{
      title: "Forms & inputs",
      slugs: ~w(input textarea select native-select checkbox radio-group switch toggle
                toggle-group label field input-group input-otp slider combobox calendar
                date-picker date-field date-range-picker time-picker time-field range-calendar multi-select chip-row
                dropzone rating filter validator)
    },
    %{
      title: "Actions",
      slugs: ~w(button button-group dropdown-menu command command-menu swap)
    },
    %{
      title: "Navigation",
      slugs:
        ~w(breadcrumb pagination tabs tab-nav record-tabs section-nav navigation-menu menubar sidebar
                dock link steps navbar)
    },
    %{
      title: "Overlays",
      slugs: ~w(dialog alert-dialog sheet drawer popover hover-card tooltip context-menu)
    },
    %{
      title: "Feedback & status",
      slugs:
        ~w(alert sonner progress radial-progress skeleton spinner badge indicator status countdown)
    },
    %{
      title: "Data display",
      slugs: ~w(table data-table table-toolbar table-card empty card avatar item attachment stat
                code-block chart number-card timeline list kbd accordion collapsible carousel)
    },
    %{
      title: "Conversation",
      slugs: ~w(message bubble marker chat message-scroller trace prompt-input)
    },
    %{
      title: "Layout",
      slugs:
        ~w(separator aspect-ratio scroll-area resizable reveal stack footer hero typography mockup
                mask)
    }
  ]

  @doc "Sidebar groups in order, each with its components sorted alphabetically by title."
  def groups do
    # Build the spec map once and reuse it for every slug; resolving each slug
    # through `components/0` individually would rebuild + revalidate every spec
    # per slug (O(n^2) per page render).
    comps = components()

    Enum.map(@groups, fn g ->
      sorted = g.slugs |> Enum.map(&Map.fetch!(comps, &1)) |> Enum.sort_by(& &1.title)
      %{title: g.title, components: sorted}
    end)
  end

  @doc "All component slugs, in sidebar order (group order, alphabetical within each group)."
  def slugs, do: for(g <- groups(), c <- g.components, do: c.slug)

  @doc "The first component slug (landing target for /docs) - Button if present."
  def first_slug do
    slugs = slugs()
    if "button" in slugs, do: "button", else: hd(slugs)
  end

  # Old slug => new slug, for components whose page moved. Both the live
  # site and the static export redirect the old URL.
  @renamed %{"toast" => "sonner"}

  @doc "Map of renamed component slugs (old => new)."
  def renamed, do: @renamed

  @doc "Look up a component by slug, or nil."
  def component(slug), do: Map.get(components(), slug)

  @doc "Map of slug => validated `%Spec{}` (base data merged with design enrichment)."
  def components do
    enrichment = Enrichment.all()

    pages =
      all() ++
        Composition.all() ++
        Pickers.all() ++
        Overflow.all() ++
        DataPages.all() ++
        Overlays.all() ++
        CodeBlockPage.all() ++
        CommandMenuPage.all() ++
        ChatPages.all() ++
        ChartPages.all()

    for c <- pages, into: %{} do
      spec = Map.merge(c, Map.get(enrichment, c.slug, %{}))
      {c.slug, Spec.new!(spec)}
    end
  end

  # ---------------------------------------------------------------------------
  # Component definitions
  # ---------------------------------------------------------------------------
  defp all do
    [
      # ===================== CORE =====================
      %{
        slug: "button",
        title: "Button",
        description: "Displays a button or a component that looks like a button.",
        guidance: %{
          use_when: [
            "Triggering an action: submit, save, open a dialog, run a command",
            "The primary action of a view region (one btn-primary per region)"
          ],
          avoid_when: [
            "Navigation to another page - use a link (btn-link or a styled <a>)",
            "Toggling state - use toggle, switch, or toggle-group"
          ],
          sizing:
            "Default h-9 (36px) for desktop-dense UI; btn-sm (32px) in toolbars and table rows; btn-lg (40px) for compact-screen primary actions.",
          responsive:
            "On compact screens the primary action is usually full-width (btn-lg w-full) at the bottom of the content; keep ≥ 8px between adjacent buttons.",
          ios:
            "Map emphasis: primary → .borderedProminent, secondary/outline → .bordered, ghost → .borderless. Minimum 44pt hit area."
        },
        props: [
          %{
            name: "variant",
            type: "default | secondary | outline | ghost | link | destructive",
            default: "default"
          },
          %{name: "size", type: "default | sm | lg | icon", default: "default"}
        ],
        specs: %{
          anatomy: [
            %{
              part: "Container",
              description:
                "The clickable surface - sets height, padding, radius, and a 1px border."
            },
            %{part: "Label", description: "Text and/or icon, 14px / font-medium, centered."},
            %{
              part: "Icon (optional)",
              description: "16px leading or trailing glyph, 8px gap from the label."
            }
          ],
          measurements: [
            %{property: "Height", value: "2.25rem / 36px (default); btn-sm 2rem; btn-lg 2.5rem"},
            %{property: "Padding", value: "1rem inline (px-4)"},
            %{property: "Radius", value: "var(--radius-md)"},
            %{property: "Gap", value: "0.5rem (icon ↔ label)"},
            %{property: "Border", value: "1px (transparent on solid variants)"},
            %{property: "Font", value: "0.875rem / weight 500"},
            %{property: "Focus ring", value: "0 0 0 3px var(--ring) @ 50%"}
          ],
          tokens: [
            "primary",
            "primary-foreground",
            "secondary",
            "secondary-foreground",
            "ring",
            "destructive",
            "destructive-foreground"
          ],
          anatomy_svg: ~S"""
          <svg viewBox="0 0 440 168" xmlns="http://www.w3.org/2000/svg" class="w-full max-w-md" role="img" aria-label="Button anatomy diagram">
            <rect x="150" y="62" width="172" height="44" rx="8" fill="var(--primary)" />
            <g stroke="var(--primary-foreground)" stroke-width="2" stroke-linecap="round">
              <line x1="182" y1="84" x2="196" y2="84" />
              <line x1="189" y1="77" x2="189" y2="91" />
            </g>
            <text x="210" y="89" fill="var(--primary-foreground)" font-family="ui-sans-serif, system-ui" font-size="15" font-weight="500">Button</text>
            <g stroke="var(--border-color)" stroke-width="1">
              <line x1="150" y1="62" x2="98" y2="36" />
              <line x1="240" y1="106" x2="240" y2="138" />
              <line x1="189" y1="84" x2="120" y2="138" />
            </g>
            <g font-family="ui-sans-serif, system-ui" font-size="12" font-weight="600">
              <circle cx="90" cy="32" r="11" fill="var(--foreground)" /><text x="90" y="36" text-anchor="middle" fill="var(--background)">1</text>
              <circle cx="240" cy="148" r="11" fill="var(--foreground)" /><text x="240" y="152" text-anchor="middle" fill="var(--background)">2</text>
              <circle cx="112" cy="146" r="11" fill="var(--foreground)" /><text x="112" y="150" text-anchor="middle" fill="var(--background)">3</text>
            </g>
          </svg>
          """
        },
        do_dont: %{
          do: %{
            label: "One primary action per region",
            code:
              ~S(<button class="btn btn-primary">Save</button><button class="btn btn-outline">Cancel</button>)
          },
          dont: %{
            label: "Competing primary buttons",
            code:
              ~S(<button class="btn btn-primary">Save</button><button class="btn btn-primary">Cancel</button><button class="btn btn-primary">Delete</button>)
          }
        },
        accessibility: %{
          roles:
            "Native <button>. Icon-only buttons (btn-square) need an aria-label; decorative icons are aria-hidden.",
          keyboard: [
            %{keys: "Tab", action: "Move focus to / from the button"},
            %{keys: "Enter / Space", action: "Activate the button"}
          ],
          focus:
            "Visible 3px focus ring (var(--ring)); focus is never removed, only restyled via :focus-visible.",
          screen_reader:
            "Announced as a button with its label; the disabled attribute conveys the disabled state.",
          touch_target:
            "44pt minimum effective hit area on touch; h-9 (36px) is acceptable on pointer devices.",
          reduced_motion:
            "Only color/box-shadow transitions (150ms); nothing that moves, so reduced-motion is unaffected."
        },
        swiftui: %{
          code: ~S"""
          Button("Primary") { save() }
              .buttonStyle(.borderedProminent)   // secondary/outline → .bordered, ghost → .borderless
              .controlSize(.regular)             // .small ↔ btn-sm, .large ↔ btn-lg
          """,
          notes:
            "Destructive maps to .tint(.red) (or role: .destructive in menus). Keep a 44pt minimum hit area."
        },
        ios_status: :parity,
        examples: [
          %{
            title: "Variants",
            heex: ~S"""
            <.button>Primary</.button>
            <.button variant="secondary">Secondary</.button>
            <.button variant="outline">Outline</.button>
            <.button variant="ghost">Ghost</.button>
            <.button variant="link">Link</.button>
            <.button variant="destructive">Destructive</.button>
            """,
            code: ~S"""
            <button class="btn btn-primary">Primary</button>
            <button class="btn btn-secondary">Secondary</button>
            <button class="btn btn-outline">Outline</button>
            <button class="btn btn-ghost">Ghost</button>
            <button class="btn btn-link">Link</button>
            <button class="btn btn-error">Destructive</button>
            """
          },
          %{
            title: "Sizes",
            code: ~S"""
            <button class="btn btn-primary btn-sm">Small</button>
            <button class="btn btn-primary">Default</button>
            <button class="btn btn-primary btn-lg">Large</button>
            <button class="btn btn-primary btn-square" aria-label="icon">
              <span class="hero-plus size-4" aria-hidden="true"></span>
            </button>
            """
          },
          %{
            title: "States",
            code: ~S"""
            <button class="btn btn-primary" disabled>Disabled</button>
            <button class="btn btn-outline">
              <span class="hero-arrow-down-tray size-4" aria-hidden="true"></span> With icon
            </button>
            <button class="btn btn-secondary">
              <span class="loading loading-spinner loading-xs"></span> Loading
            </button>
            """
          }
        ]
      },
      %{
        slug: "badge",
        title: "Badge",
        description: "Displays a badge or a component that looks like a badge.",
        props: [
          %{
            name: "variant",
            type: "default | secondary | outline | destructive",
            default: "default"
          }
        ],
        examples: [
          %{
            title: "Variants",
            heex: ~S"""
            <.badge>Primary</.badge>
            <.badge variant="secondary">Secondary</.badge>
            <.badge variant="outline">Outline</.badge>
            <.badge variant="destructive">Destructive</.badge>
            """,
            code: ~S"""
            <span class="badge badge-primary">Primary</span>
            <span class="badge badge-secondary">Secondary</span>
            <span class="badge badge-outline">Outline</span>
            <span class="badge badge-error">Destructive</span>
            """
          }
        ]
      },
      %{
        slug: "card",
        title: "Card",
        description: "A container for grouping related content and actions.",
        guidance: %{
          use_when: [
            "Grouping related content with a clear boundary (summary + actions)",
            "Dashboard tiles, settings sections, list items with rich content"
          ],
          avoid_when: [
            "Wrapping an entire page - pages are flat, cards are islands",
            "Nesting cards inside cards - flatten or use a separator"
          ],
          sizing:
            "card-body pads 24px and the card is rounded-xl - don't add extra padding inside or override the radius.",
          responsive:
            "Cards stack single-column on compact; grid them (grid gap-4 lg:grid-cols-2/3) from expanded up.",
          ios:
            "A grouped List section or a custom rounded container (Radius.xl, 16-24pt padding) - prefer the system grouped list when content is row-like."
        },
        examples: [
          %{
            title: "With form",
            heex: ~S"""
            <.card class="w-full max-w-sm">
              <.card_body>
                <.card_title>Create project</.card_title>
                <.card_description>Deploy your new project in one click.</.card_description>
                <div class="card-actions mt-6 flex justify-between">
                  <.button variant="outline">Cancel</.button>
                  <.button>Deploy</.button>
                </div>
              </.card_body>
            </.card>
            """,
            code: ~S"""
            <div class="card w-full max-w-sm">
              <div class="card-body">
                <h3 class="card-title">Create project</h3>
                <p class="text-sm text-muted-foreground">Deploy your new project in one click.</p>
                <div class="mt-4 space-y-3">
                  <label class="block space-y-1.5">
                    <span class="text-sm font-medium">Name</span>
                    <input type="text" class="input w-full" placeholder="Name of your project" />
                  </label>
                  <label class="block space-y-1.5">
                    <span class="text-sm font-medium">Framework</span>
                    <select class="select w-full">
                      <option disabled selected>Select</option>
                      <option>Phoenix</option>
                      <option>Next.js</option>
                    </select>
                  </label>
                </div>
                <div class="card-actions mt-6 flex justify-between">
                  <button class="btn btn-outline">Cancel</button>
                  <button class="btn btn-primary">Deploy</button>
                </div>
              </div>
            </div>
            """
          },
          %{
            title: "With toggle",
            code: ~S"""
            <div class="card w-full max-w-sm">
              <div class="card-body">
                <h3 class="card-title">Notifications</h3>
                <p class="text-sm text-muted-foreground">You have 3 unread messages.</p>
                <div class="mt-4 flex items-center justify-between rounded-lg border border-base-300 p-4">
                  <div class="space-y-0.5">
                    <p class="text-sm font-medium">Push Notifications</p>
                    <p class="text-xs text-muted-foreground">Send to your device.</p>
                  </div>
                  <input type="checkbox" class="toggle" checked />
                </div>
                <div class="card-actions mt-6">
                  <button class="btn btn-primary w-full">
                    <span class="hero-check size-4" aria-hidden="true"></span> Mark all as read
                  </button>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "input",
        title: "Input",
        description: "A form input field for collecting text from the user.",
        guidance: %{
          use_when: [
            "Any free-text or typed value in a form - always via <.input field={...}>",
            "Email, password, number, date, and other native input types"
          ],
          avoid_when: [
            "Choosing from a known set - use select, radio-group, or combobox",
            "Raw <input> markup inside a <.form> (the field wiring is lost)"
          ],
          sizing:
            "Fixed h-9 with text-sm; full width of the form column (forms cap at max-w-md-lg). Labels above, 6-8px gap.",
          responsive:
            "Stack fields 16px apart (space-y-4) at every width; never two-column forms on compact.",
          ios:
            "TextField in a Form section; rely on system styling, set keyboard type and textContentType per field."
        },
        specs: %{
          anatomy: [
            %{
              part: "Label",
              description: "Field name above the control, 14px / font-medium, 6-8px gap."
            },
            %{
              part: "Control",
              description:
                "The text field - h-9 surface with a 1px border and rounded-md corners."
            },
            %{
              part: "Placeholder",
              description: "Muted hint text shown when empty (text-muted-foreground)."
            },
            %{
              part: "Error message",
              description: "Rendered below, gated on used_input?, in text-destructive."
            }
          ],
          measurements: [
            %{property: "Height", value: "2.25rem / 36px (h-9)"},
            %{property: "Padding", value: "0.75rem inline (px-3)"},
            %{property: "Radius", value: "var(--radius-md)"},
            %{property: "Border", value: "1px var(--input)"},
            %{property: "Font", value: "0.875rem / text-sm"},
            %{property: "Focus ring", value: "0 0 0 3px var(--ring) @ 50%"}
          ],
          tokens: ["background", "foreground", "muted-foreground", "input", "ring", "destructive"],
          anatomy_svg: ~S"""
          <svg viewBox="0 0 440 200" xmlns="http://www.w3.org/2000/svg" class="w-full max-w-md" role="img" aria-label="Input anatomy diagram">
            <text x="150" y="40" fill="var(--foreground)" font-family="ui-sans-serif, system-ui" font-size="13" font-weight="500">Email</text>
            <rect x="150" y="52" width="200" height="40" rx="6" fill="var(--background)" stroke="var(--input)" stroke-width="1.5" />
            <text x="166" y="77" fill="var(--muted-foreground)" font-family="ui-sans-serif, system-ui" font-size="14">you@example.com</text>
            <text x="150" y="122" fill="var(--destructive)" font-family="ui-sans-serif, system-ui" font-size="12.5">Email is required.</text>
            <g stroke="var(--border-color)" stroke-width="1">
              <line x1="188" y1="34" x2="208" y2="34" />
              <line x1="350" y1="62" x2="386" y2="44" />
              <line x1="276" y1="72" x2="300" y2="150" />
              <line x1="244" y1="118" x2="300" y2="172" />
            </g>
            <g font-family="ui-sans-serif, system-ui" font-size="12" font-weight="600">
              <circle cx="219" cy="34" r="11" fill="var(--foreground)" /><text x="219" y="38" text-anchor="middle" fill="var(--background)">1</text>
              <circle cx="394" cy="40" r="11" fill="var(--foreground)" /><text x="394" y="44" text-anchor="middle" fill="var(--background)">2</text>
              <circle cx="308" cy="156" r="11" fill="var(--foreground)" /><text x="308" y="160" text-anchor="middle" fill="var(--background)">3</text>
              <circle cx="308" cy="178" r="11" fill="var(--foreground)" /><text x="308" y="182" text-anchor="middle" fill="var(--background)">4</text>
            </g>
          </svg>
          """
        },
        do_dont: %{
          do: %{
            label: "Label every field",
            code: ~S"""
            <label class="block w-full max-w-xs space-y-1.5">
              <span class="text-sm font-medium">Email</span>
              <input type="email" class="input w-full" placeholder="you@example.com" />
            </label>
            """
          },
          dont: %{
            label: "Placeholder as the only label",
            code: ~S"""
            <input type="email" class="input w-full max-w-xs" placeholder="Email" />
            """
          }
        },
        accessibility: %{
          roles:
            "Native <input>; always paired with a <label> via the FormField. aria-invalid + aria-describedby wire to the error when present.",
          keyboard: [
            %{keys: "Tab", action: "Move focus between fields in source order"},
            %{keys: "Type", action: "Enter the value; native input behaviors apply"}
          ],
          focus:
            "Visible 3px focus ring (var(--ring)); the border shifts to the ring color on :focus-visible.",
          screen_reader:
            "Label is announced with the field; errors are linked via aria-describedby so they are read on focus.",
          touch_target:
            "44pt row height on touch - wrap the label + control so the whole row is tappable.",
          reduced_motion: "Color-only focus transition; nothing animates position."
        },
        swiftui: %{
          code: ~S"""
          TextField("you@example.com", text: $email)
              .textContentType(.emailAddress)
              .keyboardType(.emailAddress)
              .textFieldStyle(.roundedBorder)
          """,
          notes:
            "Put fields in a Form { Section { … } }; let the system own height, focus ring, and Dynamic Type."
        },
        ios_status: :parity,
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.input field={@form[:email]} type="email" label="Email" placeholder="you@example.com" />
            """,
            code: ~S"""
            <label class="block w-full max-w-sm space-y-1.5">
              <span class="text-sm font-medium">Email</span>
              <input type="email" class="input w-full" placeholder="you@example.com" />
            </label>
            """
          },
          %{
            title: "File",
            heex: ~S"""
            <.input field={@form[:picture]} type="file" label="Picture" />
            """,
            code: ~S"""
            <label class="block w-full max-w-sm space-y-1.5">
              <span class="text-sm font-medium">Picture</span>
              <input type="file" class="input w-full" />
            </label>
            """
          },
          %{
            title: "File input states",
            heex: ~S"""
            <input type="file" class="file-input w-full" />
            <input type="file" class="file-input file-input-ghost w-full" />
            <input type="file" class="file-input file-input-sm w-full" />
            <input type="file" class="file-input file-input-lg w-full" />
            <input type="file" class="file-input w-full" disabled />
            <input type="file" class="file-input w-full" aria-invalid="true" />
            """,
            code: ~S"""
            <div class="grid w-full max-w-sm gap-4">
              <label class="grid gap-1.5"><span class="text-sm font-medium">Default</span><input type="file" class="file-input w-full" /></label>
              <label class="grid gap-1.5"><span class="text-sm font-medium">Ghost</span><input type="file" class="file-input file-input-ghost w-full" /></label>
              <label class="grid gap-1.5"><span class="text-sm font-medium">Small</span><input type="file" class="file-input file-input-sm w-full" /></label>
              <label class="grid gap-1.5"><span class="text-sm font-medium">Large</span><input type="file" class="file-input file-input-lg w-full" /></label>
              <label class="grid gap-1.5"><span class="text-sm font-medium">Disabled</span><input type="file" class="file-input w-full" disabled /></label>
              <label class="grid gap-1.5">
                <span class="text-sm font-medium">With an error</span>
                <input type="file" class="file-input w-full" aria-invalid="true" aria-describedby="file-error" />
                <span id="file-error" class="text-sm text-error">Choose a file under 1 MB.</span>
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "textarea",
        title: "Textarea",
        description: "A multi-line text input field.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.textarea field={@form[:message]} label="Message" rows="3" placeholder="Type your message..." />
            """,
            code: ~S"""
            <label class="block w-full max-w-sm space-y-1.5">
              <span class="text-sm font-medium">Message</span>
              <textarea class="textarea w-full" rows="3" placeholder="Type your message..."></textarea>
            </label>
            """
          }
        ]
      },
      %{
        slug: "select",
        title: "Select",
        description:
          "Displays a list of options for the user to pick from, triggered by a button.",
        hook: true,
        props: [
          %{name: "id", type: "string (required)", default: "-"},
          %{name: "field", type: "Phoenix.HTML.FormField", default: "nil"},
          %{name: "name / value", type: "string / any (list when multiple)", default: "nil"},
          %{name: "multiple", type: "boolean", default: "false"},
          %{name: "placeholder", type: "string", default: ~s("Select…")},
          %{name: "full_width", type: "boolean", default: "false"},
          %{name: "disabled", type: "boolean", default: "false"},
          %{name: ":option value count", type: "slot", default: "-"}
        ],
        notes:
          "Form-bind with field={@form[:x]} (or name + value): a hidden input the hook keeps in sync dispatches input + change, so phx-change fires. multiple turns rows into checkboxes and posts a list - see Multi Select. The open list and the value survive LiveView patches.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.select id="fruit" placeholder="Select a fruit">
              <:option value="Apple">Apple</:option>
              <:option value="Banana">Banana</:option>
              <:option value="Blueberry">Blueberry</:option>
              <:option value="Grapes">Grapes</:option>
              <:option value="Pineapple">Pineapple</:option>
            </.select>
            """,
            code: ~S"""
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
            """
          },
          %{
            title: "Multiple",
            heex: ~S"""
            <.select id="fruits" multiple placeholder="Select fruits" aria-label="Fruits">
              <:option value="Apple">Apple</:option>
              <:option value="Banana">Banana</:option>
              <:option value="Blueberry">Blueberry</:option>
              <:option value="Grapes">Grapes</:option>
            </.select>
            """,
            code: ~S"""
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
            """
          },
          select_in_dialog_example()
        ]
      },
      %{
        slug: "native-select",
        title: "Select Native",
        description: "The native HTML select control, styled to match.",
        notes:
          "Where the browser supports customizable select (Chrome 135+, appearance: base-select), the open list is themed like the custom Select: popover surface, ring + shadow-md, rounded-md, accent highlight, check on the right. Elsewhere the OS list is used with popover colours. multiple / size list boxes keep the native rendering.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.native_select
              field={@form[:role]}
              label="Role"
              prompt="Select a role"
              options={["Admin", "Member", "Viewer"]}
            />
            """,
            code: ~S"""
            <label class="block w-full max-w-sm space-y-1.5">
              <span class="text-sm font-medium">Role</span>
              <select class="select w-full">
                <option disabled selected>Select a role</option>
                <option>Admin</option>
                <option>Member</option>
                <option>Viewer</option>
              </select>
            </label>
            """
          }
        ]
      },
      %{
        slug: "checkbox",
        title: "Checkbox",
        description: "A control that toggles between checked and unchecked.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.checkbox field={@form[:terms]} label="Accept terms and conditions" />
            <.checkbox field={@form[:newsletter]} label="Subscribe to newsletter" />
            """,
            code: ~S"""
            <div class="space-y-3">
              <label class="flex items-center gap-2 text-sm">
                <input type="checkbox" class="checkbox" checked /> Accept terms and conditions
              </label>
              <label class="flex items-center gap-2 text-sm">
                <input type="checkbox" class="checkbox" /> Subscribe to newsletter
              </label>
              <label class="flex items-center gap-2 text-sm text-muted-foreground">
                <input type="checkbox" class="checkbox" disabled /> Disabled option
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "radio-group",
        title: "Radio Group",
        description: "A set of checkable buttons where only one can be selected at a time.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.radio_group field={@form[:plan]} label="Plan">
              <:radio value="free">Free</:radio>
              <:radio value="pro">Pro</:radio>
              <:radio value="enterprise">Enterprise</:radio>
            </.radio_group>
            """,
            code: ~S"""
            <div class="space-y-3">
              <label class="flex items-center gap-2 text-sm">
                <input type="radio" name="plan" class="radio" checked /> Free
              </label>
              <label class="flex items-center gap-2 text-sm">
                <input type="radio" name="plan" class="radio" /> Pro
              </label>
              <label class="flex items-center gap-2 text-sm">
                <input type="radio" name="plan" class="radio" /> Enterprise
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "switch",
        title: "Switch",
        description: "A control that toggles between on and off states.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.switch field={@form[:airplane_mode]} label="Airplane mode" />
            <.switch field={@form[:wifi]} label="Wi-Fi" />
            """,
            code: ~S"""
            <div class="space-y-3">
              <label class="flex items-center gap-3 text-sm">
                <input type="checkbox" class="toggle" checked /> Airplane mode
              </label>
              <label class="flex items-center gap-3 text-sm">
                <input type="checkbox" class="toggle" /> Wi-Fi
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "label",
        title: "Label",
        description: "An accessible label associated with a form control.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.label for="terms">Accept terms and conditions</.label>
            """,
            code: ~S"""
            <label class="flex items-center gap-2 text-sm font-medium">
              <input type="checkbox" class="checkbox" /> Accept terms and conditions
            </label>
            """
          }
        ]
      },
      %{
        slug: "alert",
        title: "Alert",
        description: "Displays a callout for user attention.",
        props: [
          %{name: "variant", type: "default | destructive", default: "default"},
          %{name: "<:title>", type: "slot", default: "-"},
          %{name: "<:icon>", type: "slot, 16px icon left of the text", default: "-"},
          %{
            name: "<:actions>",
            type: "slot, right of the text from sm, below it on phones",
            default: "-"
          }
        ],
        notes:
          "The inner block renders in a div, so it can hold paragraphs and links. Buttons go in <:actions>, never inside the text.",
        examples: [
          %{
            title: "Default & destructive",
            center: false,
            heex: ~S"""
            <.alert>
              <:icon><.icon name="hero-information-circle" /></:icon>
              <:title>Heads up!</:title>
              You can add components to your app using the CLI.
            </.alert>

            <.alert variant="destructive">
              <:icon><.icon name="hero-exclamation-triangle" /></:icon>
              <:title>Error</:title>
              Your session has expired. Please log in again.
            </.alert>
            """,
            code: ~S"""
            <div class="w-full space-y-3">
              <div class="alert" role="alert">
                <span class="alert-icon" aria-hidden="true"><span class="hero-information-circle"></span></span>
                <div class="alert-content">
                  <h3 class="text-sm font-medium">Heads up!</h3>
                  <div class="text-sm text-muted-foreground">You can add components to your app using the CLI.</div>
                </div>
              </div>
              <div class="alert alert-error" role="alert">
                <span class="alert-icon" aria-hidden="true"><span class="hero-exclamation-triangle"></span></span>
                <div class="alert-content">
                  <h3 class="text-sm font-medium">Error</h3>
                  <div class="text-sm text-muted-foreground">Your session has expired. Please log in again.</div>
                </div>
              </div>
            </div>
            """
          },
          %{
            title: "With an action",
            center: false,
            heex: ~S"""
            <.alert>
              <:icon><.icon name="hero-inbox" /></:icon>
              <:title>New leads</:title>
              3 new leads are waiting.
              <:actions>
                <.button size="sm" navigate={~p"/leads/new"}>Go to new leads</.button>
              </:actions>
            </.alert>
            """,
            code: ~S"""
            <div class="alert w-full" role="alert">
              <span class="alert-icon" aria-hidden="true"><span class="hero-inbox"></span></span>
              <div class="alert-content">
                <h3 class="text-sm font-medium">New leads</h3>
                <div class="text-sm text-muted-foreground">3 new leads are waiting.</div>
              </div>
              <div class="alert-actions">
                <a href="#" class="btn btn-primary btn-sm">Go to new leads</a>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "tabs",
        title: "Tabs",
        description: "Layered sections of content shown one panel at a time.",
        guidance: %{
          use_when: [
            "Peer views of the same object (Details / Activity / Settings)",
            "2-5 sections the user switches between without losing context"
          ],
          avoid_when: [
            "Primary app navigation - that's the dock/navbar/sidebar's job",
            "Sequential steps - use steps + explicit next/back actions",
            "Tabs that are links (views, settings sections) or may not fit - use <.tab_nav>, which overflows into a More menu"
          ],
          sizing:
            "An h-9 muted list with p-[3px]; triggers fill it less 1px (29px), text-sm. Active is the white box in light, bg-input/30 with an input border in dark. Don't restyle.",
          responsive:
            "Tabs stay horizontal at all widths; if labels crowd on compact, shorten the labels - never wrap to two rows or scroll. A row that can outgrow its width is <.tab_nav>.",
          ios:
            "A segmented Picker (.pickerStyle(.segmented)) for 2-4 peers; never a nested TabView."
        },
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.tabs id="settings">
              <:tab label="Account" checked>Account settings…</:tab>
              <:tab label="Password">Password settings…</:tab>
              <:tab label="Notifications">Notification settings…</:tab>
            </.tabs>
            """,
            code: ~S"""
            <div role="tablist" class="tabs tabs-box w-fit">
              <input type="radio" name="demo_tabs" class="tab" aria-label="Account" checked />
              <input type="radio" name="demo_tabs" class="tab" aria-label="Password" />
              <input type="radio" name="demo_tabs" class="tab" aria-label="Notifications" />
            </div>
            """
          }
        ]
      },
      %{
        slug: "table",
        title: "Table",
        description: "A responsive table for displaying rows of data.",
        guidance: %{
          use_when: [
            "Scanning and comparing records across a few columns",
            "Static or lightly interactive row data (use <.table> with <:col> slots)",
            "A long list in a card that fills the window: <.table scroll> keeps the header put while the body scrolls"
          ],
          avoid_when: [
            "A list page with sorting, selection or filters - use data-table",
            "Compact screens with many columns - restructure as a card list"
          ],
          sizing:
            "text-sm rows; wrap in a card for the border (class recipe) - no extra cell padding.",
          responsive:
            "Tables don't shrink gracefully: below medium, show fewer columns or switch to stacked cards/list rows.",
          ios: "A List with custom row layout; columns become labeled lines within the row."
        },
        examples: [
          %{
            title: "Default",
            center: false,
            heex: ~S"""
            <.table id="invoices" rows={@invoices}>
              <:col :let={invoice} label="Invoice">{invoice.id}</:col>
              <:col :let={invoice} label="Status">{invoice.status}</:col>
              <:col :let={invoice} label="Method">{invoice.method}</:col>
              <:col :let={invoice} label="Amount">{invoice.amount}</:col>
            </.table>
            """,
            code: ~S"""
            <div class="card w-full overflow-hidden">
              <table class="table">
                <thead>
                  <tr>
                    <th>Invoice</th>
                    <th>Status</th>
                    <th>Method</th>
                    <th class="text-right">Amount</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <td class="font-medium">INV001</td>
                    <td><span class="badge badge-secondary">Paid</span></td>
                    <td>Credit Card</td>
                    <td class="text-right">$250.00</td>
                  </tr>
                  <tr>
                    <td class="font-medium">INV002</td>
                    <td><span class="badge badge-outline">Pending</span></td>
                    <td>PayPal</td>
                    <td class="text-right">$150.00</td>
                  </tr>
                  <tr>
                    <td class="font-medium">INV003</td>
                    <td><span class="badge badge-error">Unpaid</span></td>
                    <td>Bank Transfer</td>
                    <td class="text-right">$350.00</td>
                  </tr>
                </tbody>
              </table>
            </div>
            """
          },
          DataPages.table_scroll_example()
        ]
      },
      %{
        slug: "separator",
        title: "Separator",
        description: "Visually or semantically separates content.",
        props: [
          %{name: "orientation", type: "horizontal | vertical", default: "horizontal"}
        ],
        examples: [
          %{
            title: "Horizontal & vertical",
            center: false,
            heex: ~S"""
            <.separator />
            <.separator orientation="vertical" />
            """,
            code: ~S"""
            <div class="w-full max-w-sm">
              <div class="space-y-1">
                <p class="text-sm font-medium leading-none">Radix Primitives</p>
                <p class="text-sm text-muted-foreground">An open-source UI component library.</p>
              </div>
              <div class="divider my-3"></div>
              <div class="flex h-5 items-center gap-4 text-sm">
                <span>Blog</span>
                <div class="divider divider-horizontal"></div>
                <span>Docs</span>
                <div class="divider divider-horizontal"></div>
                <span>Source</span>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "accordion",
        title: "Accordion",
        description: "Vertically stacked, expandable sections.",
        notes:
          "Two opt-ins turn it into a full section card: <:header> puts content above the rows in the same card (padded like a card body: a card_title, a card_description, maybe an action), and flush runs the rows edge to edge, each trigger and its content keeping the card's 24px inset, with a 1px line under the header and between rows (none under the last). Without either, it renders exactly as the default example.",
        examples: [
          %{
            title: "Default",
            center: false,
            heex: ~S"""
            <.accordion id="faq">
              <:section title="Is it accessible?" open>
                Yes. It adheres to the WAI-ARIA design pattern.
              </:section>
              <:section title="Is it styled?">
                Yes. It comes with shadcn-matched styles out of the box.
              </:section>
              <:section title="Is it animated?">
                Yes. It uses a smooth height transition.
              </:section>
            </.accordion>
            """,
            code: ~S"""
            <div class="card w-full">
              <div class="card-body py-1">
                <div class="collapse collapse-arrow">
                  <input type="checkbox" checked />
                  <div class="collapse-title">Is it accessible?</div>
                  <div class="collapse-content">Yes. It adheres to the WAI-ARIA design pattern.</div>
                </div>
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title">Is it styled?</div>
                  <div class="collapse-content">Yes. It comes with shadcn-matched styles out of the box.</div>
                </div>
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title">Is it animated?</div>
                  <div class="collapse-content">Yes. It uses a smooth height transition.</div>
                </div>
              </div>
            </div>
            """
          },
          %{
            title: "Section card (header + flush rows)",
            center: false,
            heex: ~S"""
            <.accordion id="job-timeline" flush multiple>
              <:header>
                <div class="flex items-start justify-between gap-4">
                  <div class="flex flex-col gap-1.5">
                    <.card_title>Timeline</.card_title>
                    <.card_description>Every step of this job so far.</.card_description>
                  </div>
                  <.badge variant="secondary">4 steps</.badge>
                </div>
              </:header>
              <:section title="Inquiry received" open>
                <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <dt class="text-xs">Source</dt>
                    <dd class="text-foreground">Website form</dd>
                  </div>
                  <div>
                    <dt class="text-xs">Received</dt>
                    <dd class="text-foreground">Mon, Oct 5, 9:12 AM</dd>
                  </div>
                </dl>
              </:section>
              <:section title="Site visit scheduled">
                <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <dt class="text-xs">Assigned to</dt>
                    <dd class="text-foreground">Pat Rivera</dd>
                  </div>
                  <div>
                    <dt class="text-xs">Visit</dt>
                    <dd class="text-foreground">Wed, Oct 7, 2:00 PM</dd>
                  </div>
                </dl>
              </:section>
              <:section title="Estimate sent">
                <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <dt class="text-xs">Amount</dt>
                    <dd class="text-foreground">$12,480</dd>
                  </div>
                  <div>
                    <dt class="text-xs">Sent</dt>
                    <dd class="text-foreground">Thu, Oct 8, 4:30 PM</dd>
                  </div>
                </dl>
              </:section>
              <:section title="Contract signed">
                <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <dt class="text-xs">Signed by</dt>
                    <dd class="text-foreground">Jordan Lee</dd>
                  </div>
                  <div>
                    <dt class="text-xs">Signed</dt>
                    <dd class="text-foreground">Fri, Oct 9, 11:05 AM</dd>
                  </div>
                </dl>
              </:section>
            </.accordion>
            """,
            code: ~S"""
            <div class="card w-full accordion-flush">
              <div class="card-body accordion-header">
                <div class="flex items-start justify-between gap-4">
                  <div class="flex flex-col gap-1.5">
                    <h3 class="card-title">Timeline</h3>
                    <p class="text-sm text-muted-foreground">Every step of this job so far.</p>
                  </div>
                  <span class="badge badge-secondary">4 steps</span>
                </div>
              </div>
              <div class="accordion-rows">
                <div class="collapse collapse-arrow">
                  <input type="checkbox" checked />
                  <div class="collapse-title">Inquiry received</div>
                  <div class="collapse-content">
                    <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <div><dt class="text-xs">Source</dt><dd class="text-foreground">Website form</dd></div>
                      <div><dt class="text-xs">Received</dt><dd class="text-foreground">Mon, Oct 5, 9:12 AM</dd></div>
                    </dl>
                  </div>
                </div>
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title">Site visit scheduled</div>
                  <div class="collapse-content">
                    <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <div><dt class="text-xs">Assigned to</dt><dd class="text-foreground">Pat Rivera</dd></div>
                      <div><dt class="text-xs">Visit</dt><dd class="text-foreground">Wed, Oct 7, 2:00 PM</dd></div>
                    </dl>
                  </div>
                </div>
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title">Estimate sent</div>
                  <div class="collapse-content">
                    <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <div><dt class="text-xs">Amount</dt><dd class="text-foreground">$12,480</dd></div>
                      <div><dt class="text-xs">Sent</dt><dd class="text-foreground">Thu, Oct 8, 4:30 PM</dd></div>
                    </dl>
                  </div>
                </div>
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title">Contract signed</div>
                  <div class="collapse-content">
                    <dl class="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <div><dt class="text-xs">Signed by</dt><dd class="text-foreground">Jordan Lee</dd></div>
                      <div><dt class="text-xs">Signed</dt><dd class="text-foreground">Fri, Oct 9, 11:05 AM</dd></div>
                    </dl>
                  </div>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "avatar",
        title: "Avatar",
        description: "An image element with a text fallback.",
        notes:
          "Size an avatar with a width in class (default w-10). The initials follow it: 10px at w-6, text-xs at w-8, text-sm at w-10, text-base from w-12 (size-* works too). A text size in class beside the width wins: class=\"w-6 text-xs\". In plain HTML, put the text size on the sized div, not the span.",
        examples: [
          %{
            title: "Placeholders & group",
            heex: ~S"""
            <.avatar fallback="JD" />
            <.avatar fallback="UI" shape="rounded-lg" />
            <.avatar_group>
              <.avatar fallback="AB" />
              <.avatar fallback="CD" />
              <.avatar fallback="+3" />
            </.avatar_group>
            """,
            code: ~S"""
            <div class="flex items-center gap-4">
              <div class="avatar avatar-placeholder">
                <div class="rounded-full text-sm w-10"><span class="font-medium">JD</span></div>
              </div>
              <div class="avatar avatar-placeholder">
                <div class="rounded-lg text-sm w-10"><span class="font-medium">UI</span></div>
              </div>
              <div class="avatar-group -space-x-3">
                <div class="avatar avatar-placeholder">
                  <div class="rounded-full text-sm w-10"><span class="font-medium">AB</span></div>
                </div>
                <div class="avatar avatar-placeholder">
                  <div class="rounded-full text-sm w-10"><span class="font-medium">CD</span></div>
                </div>
                <div class="avatar avatar-placeholder">
                  <div class="rounded-full text-sm w-10"><span class="font-medium">+3</span></div>
                </div>
              </div>
            </div>
            """
          },
          %{
            title: "Sizes",
            heex: ~S"""
            <.avatar fallback="KU" class="w-6" />
            <.avatar fallback="KU" class="w-8" />
            <.avatar fallback="KU" />
            <.avatar fallback="KU" class="w-12" />
            <.avatar fallback="KU" class="w-6 text-xs" />
            """,
            code: ~S"""
            <div class="flex items-center gap-4">
              <div class="avatar avatar-placeholder">
                <div class="rounded-full text-[0.625rem] w-6"><span class="font-medium">KU</span></div>
              </div>
              <div class="avatar avatar-placeholder">
                <div class="rounded-full text-xs w-8"><span class="font-medium">KU</span></div>
              </div>
              <div class="avatar avatar-placeholder">
                <div class="rounded-full text-sm w-10"><span class="font-medium">KU</span></div>
              </div>
              <div class="avatar avatar-placeholder">
                <div class="rounded-full text-base w-12"><span class="font-medium">KU</span></div>
              </div>
              <div class="avatar avatar-placeholder">
                <div class="rounded-full w-6 text-xs"><span class="font-medium">KU</span></div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "breadcrumb",
        title: "Breadcrumb",
        description: "Displays the path to the current resource.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.breadcrumb>
              <:item navigate={~p"/"}>Home</:item>
              <:item navigate={~p"/docs"}>Components</:item>
              <:item>Breadcrumb</:item>
            </.breadcrumb>
            """,
            code: ~S"""
            <nav class="breadcrumbs text-sm" aria-label="Breadcrumb">
              <ul>
                <li><a href="#">Home</a></li>
                <li><a href="#">Components</a></li>
                <li><span aria-current="page">Breadcrumb</span></li>
              </ul>
            </nav>
            """
          }
        ]
      },
      %{
        slug: "dropdown-menu",
        title: "Dropdown Menu",
        description: "A menu of actions or links triggered by a button.",
        guidance: %{
          use_when: [
            "3-8 secondary actions behind one trigger (row actions, ⋯ menus)",
            "Account/user menus in the navbar"
          ],
          avoid_when: [
            "A single action - show the button directly",
            "Choosing a form value - use select or combobox",
            "More than ~8 items - use a command palette or a dedicated page"
          ],
          sizing:
            "Menu items are text-sm with rounded-sm; destructive item last, `variant=\"destructive\"` with a `confirm` that names the object. Opt-in item attrs leave existing items untouched.",
          responsive:
            "Menus are fine on touch (items are full-width rows); ensure the trigger itself meets the 44pt floor.",
          ios: "Menu attached to a button (or context menu on long-press); destructive role last."
        },
        props: [
          %{name: "trigger_class", type: "classes", default: ~s("btn btn-outline")},
          %{name: "chevron", type: "boolean", default: "true"},
          %{name: "aria-label", type: "string (icon-only triggers)", default: "nil"},
          %{name: "align", type: "start | end", default: "start"},
          %{name: "class", type: "menu panel classes", default: ~s("w-48")},
          %{name: "close_on_select", type: "boolean (opt in)", default: "false"},
          %{name: ":item class / phx-click / phx-value-id", type: "slot attrs", default: "-"},
          %{name: ":item variant", type: "destructive (opt in)", default: "nil"},
          %{name: ":item confirm", type: "string, data-confirm (opt in)", default: "nil"},
          %{name: ":item values", type: "map, phx-value-<key> (opt in)", default: "nil"},
          %{name: ":item id", type: "string (opt in)", default: "nil"},
          %{name: ":item disabled", type: "boolean (opt in)", default: "false"}
        ],
        notes:
          "The menu is floating content at z-50, so it opens above sticky table headers, toolbars and bottom bars (z-10). Dialogs and sheets render in the browser's top layer, above both. Item attributes variant, confirm, values, id and disabled, and the menu's close_on_select, are opt in: items without them render exactly as before. confirm renders data-confirm, which phoenix_html (imported in a stock Phoenix app.js) turns into a browser confirm before phx-click is sent; name the object, e.g. \"Remove Acme Marketing from Pat?\".",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.dropdown_menu>
              <:trigger>Open menu</:trigger>
              <:label>My Account</:label>
              <:item><.link navigate={~p"/profile"}>Profile</.link></:item>
              <:item>Billing</:item>
              <:item>Settings</:item>
              <:item phx-click="logout" class="text-destructive">Log out</:item>
            </.dropdown_menu>
            """,
            code: ~S"""
            <div class="dropdown">
              <div tabindex="0" role="button" class="btn btn-outline">
                Open menu <span class="hero-chevron-down size-4" aria-hidden="true"></span>
              </div>
              <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-48">
                <li class="menu-title">My Account</li>
                <li><a>Profile</a></li>
                <li><a>Billing</a></li>
                <li><a>Settings</a></li>
                <li><a class="text-destructive">Log out</a></li>
              </ul>
            </div>
            """
          },
          %{
            title: "Icon-only trigger (row actions)",
            heex: ~S"""
            <.dropdown_menu
              trigger_class="btn btn-ghost btn-square btn-sm"
              chevron={false}
              aria-label="More actions"
              align="end"
              class="w-40"
            >
              <:trigger><.icon name="hero-ellipsis-horizontal" class="size-4" /></:trigger>
              <:item phx-click="edit" phx-value-id={@row.id}>Edit</:item>
              <:item phx-click="duplicate" phx-value-id={@row.id}>Duplicate</:item>
              <:item phx-click="delete" phx-value-id={@row.id} class="text-destructive">Delete</:item>
            </.dropdown_menu>
            """,
            code: ~S"""
            <div class="dropdown dropdown-end">
              <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="More actions">
                <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
              </div>
              <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-40">
                <li><a>Edit</a></li>
                <li><a>Duplicate</a></li>
                <li><a class="text-destructive">Delete</a></li>
              </ul>
            </div>
            """
          },
          %{
            title: "Row actions with a confirmed, destructive Remove",
            heex: ~S"""
            <.dropdown_menu
              trigger_class="btn btn-ghost btn-square btn-sm"
              chevron={false}
              aria-label={"Actions for #{@member.name}"}
              align="end"
              class="w-40"
              close_on_select
            >
              <:trigger><.icon name="hero-ellipsis-horizontal" class="size-4" /></:trigger>
              <:item phx-click="edit" phx-value-id={@member.id}>Edit</:item>
              <:item disabled>Transfer</:item>
              <:item
                phx-click="remove"
                values={%{user_id: @member.id, team_id: @team.id}}
                variant="destructive"
                confirm={"Remove #{@team.name} from #{@member.name}?"}
              >
                Remove
              </:item>
            </.dropdown_menu>
            """,
            code: ~S"""
            <div class="dropdown dropdown-end" data-close-on-select>
              <div tabindex="0" role="button" class="btn btn-ghost btn-square btn-sm" aria-label="Actions for Pat">
                <span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span>
              </div>
              <ul tabindex="0" class="dropdown-content menu z-50 mt-2 w-40">
                <li><a>Edit</a></li>
                <li><a aria-disabled="true">Transfer</a></li>
                <li>
                  <a class="text-destructive" data-variant="destructive" data-confirm="Remove Acme Marketing from Pat?">Remove</a>
                </li>
              </ul>
            </div>
            """
          }
        ]
      },
      %{
        slug: "dialog",
        title: "Dialog",
        description: "A modal window overlaid on the page.",
        guidance: %{
          use_when: [
            "A focused task that blocks the page until done (confirm, short form)",
            "Destructive confirmations that name the object"
          ],
          avoid_when: [
            "Long or multi-step flows - navigate to a page instead",
            "Content the user may want to keep visible alongside the page - use sheet"
          ],
          sizing:
            "The modal box is rounded-lg with shadow-sm and its own padding; forms inside follow the form rules (fields 16px apart).",
          responsive:
            "On compact screens prefer a bottom drawer for touch reach; dialogs that stay dialogs should be near-full-width.",
          ios:
            ".sheet for tasks (with detents), .alert only for short confirmations - never recreate web-style modals."
        },
        specs: %{
          anatomy: [
            %{
              part: "Trigger",
              description: "The control that opens the dialog (calls id.showModal())."
            },
            %{
              part: "Backdrop",
              description:
                "Dimmed overlay behind the box; clicking it closes via the dialog form."
            },
            %{
              part: "Modal box",
              description: "Centered surface - rounded-lg, shadow-sm, its own padding."
            },
            %{
              part: "Title / Description",
              description: "Heading and supporting text at the top of the box; stays put."
            },
            %{
              part: "Body",
              description:
                "Everything between the header and the buttons; the only part that scrolls. A 1px line shows while content is under the header or the buttons."
            },
            %{
              part: "Actions",
              description:
                "Trailing button row at the bottom of the box; stays put. Cancel uses method=\"dialog\"."
            }
          ],
          measurements: [
            %{property: "Box radius", value: "var(--radius-lg)"},
            %{property: "Elevation", value: "shadow-sm (flat by design)"},
            %{
              property: "Max width",
              value: "near-full-width on compact; the component caps it otherwise"
            },
            %{
              property: "Max height",
              value:
                "100dvh - 2rem on phones, 100dvh - 4rem from sm: never touches the window's top or bottom"
            },
            %{property: "Backdrop", value: "dimmed scrim; enter/exit animation is preserved"}
          ],
          tokens: [
            "popover",
            "popover-foreground",
            "background",
            "border-color",
            "muted-foreground"
          ]
        },
        do_dont: %{
          do: %{
            label: "Short, focused confirmation",
            code: ~S"""
            <div class="w-64 rounded-lg border border-base-300 bg-popover p-5 text-left text-popover-foreground shadow-sm">
              <h3 class="text-base font-semibold">Delete file?</h3>
              <p class="py-2 text-sm text-muted-foreground">This can't be undone.</p>
              <div class="flex justify-end gap-2">
                <button class="btn btn-sm btn-outline">Cancel</button>
                <button class="btn btn-sm btn-error">Delete</button>
              </div>
            </div>
            """
          },
          dont: %{
            label: "A long form that belongs on a page",
            code: ~S"""
            <div class="w-64 space-y-2 rounded-lg border border-base-300 bg-popover p-5 text-left text-popover-foreground shadow-sm">
              <h3 class="text-base font-semibold">New customer</h3>
              <input class="input input-sm w-full" placeholder="Name" />
              <input class="input input-sm w-full" placeholder="Address" />
              <input class="input input-sm w-full" placeholder="Phone" />
              <input class="input input-sm w-full" placeholder="Email" />
              <input class="input input-sm w-full" placeholder="Notes" />
            </div>
            """
          }
        },
        accessibility: %{
          roles:
            "Native <dialog> opened with showModal() - the browser provides the modal role, focus trap, and inert background.",
          keyboard: [
            %{keys: "Esc", action: "Close the dialog (native)"},
            %{
              keys: "Tab / Shift+Tab",
              action: "Cycle focus within the dialog only (focus is trapped)"
            },
            %{keys: "Enter", action: "Activate the focused action"}
          ],
          focus:
            "Focus moves into the dialog on open and returns to the trigger on close; the 3px ring applies to controls inside.",
          screen_reader:
            "Announced as a modal dialog; give it an accessible name via the <:title> (aria-labelledby).",
          touch_target:
            "Action buttons keep the 44pt touch minimum; on compact prefer a bottom drawer for reach.",
          reduced_motion:
            "The open/close animation is exempt from the instant-theme rule; honor prefers-reduced-motion to skip it."
        },
        swiftui: %{
          code: ~S"""
          .sheet(isPresented: $isPresented) {        // tasks / short forms
              ConfirmView()
                  .presentationDetents([.medium, .large])
          }
          // short confirmations only:
          .alert("Are you sure?", isPresented: $confirm) { … }
          """,
          notes:
            "iOS has no web-style modal - use .sheet (with detents) for tasks and .alert for short confirmations."
        },
        ios_status: :partial,
        notes:
          "It keeps a margin above and below it (16px on phones, 32px from sm). A tall one keeps its title, description and buttons on screen and scrolls only the body between them, like a sheet; menus and pickers in the body float above the dialog and follow their trigger as it scrolls. Open it from the browser when a button opens it (the :trigger slot or phx-click={show_modal(id)}, no round trip), and from the server when the server makes the decision (unsaved changes, a step that needs the server first): push_show_modal(socket, id) / push_hide_modal(socket, id) in an event handler, or show={@assign} with on_close (an event run when the person closes it, so the assign turns false again). Closing from the server doesn't run on_close.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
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
            """,
            code: ~S"""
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
            """
          },
          DataPages.dialog_scroll_example(),
          DataPages.dialog_from_server_example()
        ]
      },
      %{
        slug: "tooltip",
        title: "Tooltip",
        description: "A floating label shown on hover or focus.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.tooltip tip="Tooltip text">
              <.button variant="secondary">Hover me</.button>
            </.tooltip>
            """,
            code: ~S"""
            <div class="tooltip" data-tip="Tooltip text">
              <button class="btn btn-secondary">Hover me</button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "progress",
        title: "Progress",
        description: "Displays an indicator showing completion progress.",
        examples: [
          %{
            title: "Default",
            center: false,
            heex: ~S"""
            <.progress value={60} />
            """,
            code: ~S"""
            <progress class="progress w-full" value="60" max="100"></progress>
            """
          }
        ]
      },
      %{
        slug: "skeleton",
        title: "Skeleton",
        description: "A placeholder preview while content is loading.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.skeleton class="h-10 w-10 rounded-full" />
            <.skeleton class="h-3 w-40" />
            <.skeleton class="h-3 w-24" />
            """,
            code: ~S"""
            <div class="flex items-center gap-3">
              <div class="skeleton h-10 w-10 rounded-full"></div>
              <div class="space-y-2">
                <div class="skeleton h-3 w-40"></div>
                <div class="skeleton h-3 w-24"></div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "kbd",
        title: "Kbd",
        description: "Displays keyboard keys or shortcuts inline.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <p class="text-sm text-muted-foreground">
              Press <kbd class="kbd">⌘</kbd> <kbd class="kbd">K</kbd> to open the command menu.
            </p>
            """
          }
        ]
      },
      %{
        slug: "slider",
        title: "Slider",
        description: "An input for selecting a value from a range.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <input type="range" min="0" max="100" value="50" class="range w-full" />
            """
          }
        ]
      },
      %{
        slug: "spinner",
        title: "Spinner",
        description: "An animated loading indicator.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.spinner />
            <.spinner size="loading-sm" />
            <.button><.spinner size="loading-xs" /> Please wait</.button>
            """,
            code: ~S"""
            <div class="flex items-center gap-4">
              <span class="loading loading-spinner"></span>
              <span class="loading loading-spinner loading-sm"></span>
              <button class="btn btn-primary">
                <span class="loading loading-spinner loading-xs"></span> Please wait
              </button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "pagination",
        title: "Pagination",
        description: "Navigation for moving between pages of content.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.pagination page={@page} total_pages={@total_pages} path={fn p -> ~p"/items?page=#{p}" end} />
            <.pagination page={@page} total_pages={@total_pages} event="paginate" />
            """,
            code: ~S"""
            <nav class="flex items-center gap-1">
              <button class="btn btn-ghost btn-sm gap-1 px-2.5">
                <span class="hero-chevron-left size-4" aria-hidden="true"></span> Previous
              </button>
              <button class="btn btn-ghost btn-sm btn-square">1</button>
              <button class="btn btn-outline btn-sm btn-square">2</button>
              <button class="btn btn-ghost btn-sm btn-square">3</button>
              <span class="px-1.5 text-sm text-muted-foreground">…</span>
              <button class="btn btn-ghost btn-sm btn-square">8</button>
              <button class="btn btn-ghost btn-sm gap-1 px-2.5">
                Next <span class="hero-chevron-right size-4" aria-hidden="true"></span>
              </button>
            </nav>
            """
          }
        ]
      },
      %{
        slug: "popover",
        title: "Popover",
        description: "Rich floating content triggered by a button.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.popover>
              <:trigger>Open popover</:trigger>
              <div class="space-y-1">
                <h4 class="text-sm font-medium leading-none">Dimensions</h4>
                <p class="text-sm text-muted-foreground">Set the dimensions for the layer.</p>
              </div>
            </.popover>
            """,
            code: ~S"""
            <div class="dropdown">
              <div tabindex="0" role="button" class="btn btn-outline">Open popover</div>
              <div tabindex="0" class="dropdown-content z-50 mt-2 w-72 p-4">
                <div class="space-y-3">
                  <div class="space-y-1">
                    <h4 class="text-sm font-medium leading-none">Dimensions</h4>
                    <p class="text-sm text-muted-foreground">Set the dimensions for the layer.</p>
                  </div>
                  <div class="grid grid-cols-3 items-center gap-3 text-sm">
                    <label for="pop-w">Width</label>
                    <input id="pop-w" class="input col-span-2 h-8" value="100%" />
                    <label for="pop-h">Height</label>
                    <input id="pop-h" class="input col-span-2 h-8" value="25px" />
                  </div>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "sonner",
        title: "Sonner",
        description:
          "An opinionated toast component: stacked, swipeable, auto-dismissing notifications.",
        hook: true,
        guidance: %{
          use_when: [
            "Confirming a completed action the user doesn't need to act on (\"Saved\")",
            "Background results (export finished, message sent), optionally with an Undo action",
            "Long-running work: a loading toast that resolves to success or error (toast.promise)"
          ],
          avoid_when: [
            "Errors that need action - show inline errors or an alert in place",
            "Anything the user must read - toasts disappear",
            "Form validation - use field errors"
          ],
          sizing:
            "356px wide, 16px padding, 14px between stacked toasts; one-line title, optional description and one action.",
          responsive:
            "Full width minus 16px gutters under 600px. Bottom-center keeps toasts in the thumb zone on compact screens; bottom-right on expanded.",
          ios:
            "No system toast: prefer an in-place state change; if needed, a brief overlay announced with UIAccessibility.post(notification: .announcement)."
        },
        props: [
          %{
            name: "position",
            type:
              "top-left | top-center | top-right | bottom-left | bottom-center | bottom-right",
            default: "bottom-right"
          },
          %{name: "rich_colors", type: "boolean", default: "false"},
          %{name: "close_button", type: "boolean", default: "false"},
          %{name: "expand", type: "boolean", default: "false"},
          %{name: "invert", type: "boolean", default: "false"},
          %{name: "theme", type: "auto | light | dark | system", default: "auto"},
          %{name: "duration", type: "integer (ms) | :infinity", default: "4000"},
          %{name: "visible_toasts", type: "integer", default: "3"},
          %{name: "gap", type: "integer (px)", default: "14"},
          %{
            name: "offset / mobile_offset",
            type: "integer | string | %{top:, right:, bottom:, left:}",
            default: "24px / 16px"
          },
          %{name: "hotkey", type: "list", default: "[\"altKey\", \"KeyT\"]"},
          %{name: "dir", type: "auto | ltr | rtl", default: "auto"},
          %{name: "swipe_directions", type: "list", default: "the position's edges"},
          %{name: "toast_options", type: "map", default: "%{}"},
          %{name: "toaster_id", type: "string", default: "nil"},
          %{
            name: "<:success_icon> … <:close_icon>",
            type: "slots",
            default: "lucide icons"
          }
        ],
        notes:
          "A port of svelte-sonner, set up as shadcn-svelte ships it: same markup, timings and stylesheet, with the popover colours and lucide icons. Render one <.toaster /> in the root layout. From JS: import { toast } from \"shadcn_daisyui\" and call toast(), toast.success() / info / warning / error / loading, toast.promise(), toast.custom(), toast.dismiss(), toast.getActiveToasts(). From a LiveView: push_toast(socket, \"Saved\", type: :success, action: %{label: \"Undo\", event: \"undo\"}); a button with reload: true (action: %{label: \"Reload\", reload: true}, or { label, reload: true } in JS) reloads the page in the browser. After a deploy, ShadcnDaisyui.NewVersion on every LiveView (mix shadcn_daisyui.install adds it to the app's live_view macro) shows a sticky Reload toast on pages opened earlier. Toasts live in the browser's top layer and follow into an open sheet, dialog, drawer or command palette, so they show above it and stay clickable without taking focus; Esc still closes the modal. Phoenix flashes (<.flash> / put_flash) render through the same toaster: info shows a success check and clears after 5 seconds with no close button, errors stay until closed with theirs.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <%!-- once, in root.html.heex --%>
            <.toaster />

            <%!-- from a LiveView event handler --%>
            {:noreply,
             push_toast(socket, "Event has been created",
               description: "Sunday, December 03, 2023 at 9:00 AM",
               action: %{label: "Undo", event: "undo-create", value: %{id: event.id}}
             )}
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Sunday, December 03, 2023 at 9:00 AM" data-toast-action="Undo">Show Toast</button>
            """
          },
          %{
            title: "Types",
            heex: ~S"""
            push_toast(socket, "Event has been created", type: :success)
            push_toast(socket, "Be at the area 10 minutes before the event time", type: :info)
            push_toast(socket, "Event start time cannot be earlier than 8am", type: :warning)
            push_toast(socket, "Event has not been created", type: :error)
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <div class="flex flex-wrap justify-center gap-2">
              <button class="btn btn-outline" data-toast="Event has been created">Default</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-type="success">Success</button>
              <button class="btn btn-outline" data-toast="Be at the area 10 minutes before the event time" data-toast-type="info">Info</button>
              <button class="btn btn-outline" data-toast="Event start time cannot be earlier than 8am" data-toast-type="warning">Warning</button>
              <button class="btn btn-outline" data-toast="Event has not been created" data-toast-type="error">Error</button>
              <button class="btn btn-outline" data-toast-promise="Event">Promise</button>
            </div>
            """
          },
          %{
            title: "Description",
            heex: ~S"""
            push_toast(socket, "Event has been created", description: "Monday, January 3rd at 6:00pm")
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Monday, January 3rd at 6:00pm">Show Toast</button>
            """
          },
          %{
            title: "Position",
            heex: ~S"""
            <%!-- toaster-wide --%>
            <.toaster position="top-center" />

            <%!-- or per toast --%>
            push_toast(socket, "Event has been created", position: "top-left")
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <div class="flex flex-wrap justify-center gap-2">
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="top-left">Top Left</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="top-center">Top Center</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="top-right">Top Right</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="bottom-left">Bottom Left</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="bottom-center">Bottom Center</button>
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-position="bottom-right">Bottom Right</button>
            </div>
            """
          },
          %{
            title: "Rich colors",
            heex: ~S"""
            <%!-- every toast --%>
            <.toaster rich_colors />

            <%!-- or one --%>
            push_toast(socket, "Event has been created", type: :success, rich_colors: true)
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <div class="flex flex-wrap justify-center gap-2">
              <button class="btn btn-outline" data-toast="Event has been created" data-toast-type="success" data-toast-rich>Success</button>
              <button class="btn btn-outline" data-toast="Be at the area 10 minutes before the event time" data-toast-type="info" data-toast-rich>Info</button>
              <button class="btn btn-outline" data-toast="Event start time cannot be earlier than 8am" data-toast-type="warning" data-toast-rich>Warning</button>
              <button class="btn btn-outline" data-toast="Event has not been created" data-toast-type="error" data-toast-rich>Error</button>
            </div>
            """
          },
          %{
            title: "Action and cancel",
            heex: ~S"""
            push_toast(socket, "Event has been created",
              description: "Sunday, December 03, 2023 at 9:00 AM",
              action: %{label: "Undo", event: "undo", value: %{id: event.id}},
              cancel: %{label: "Dismiss"}
            )
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Sunday, December 03, 2023 at 9:00 AM" data-toast-action="Undo" data-toast-cancel="Dismiss">Show Toast</button>
            """
          },
          %{
            title: "Close button",
            heex: ~S"""
            <%!-- every toast --%>
            <.toaster close_button />

            <%!-- or one --%>
            push_toast(socket, "Event has been created", close_button: true)
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Monday, January 3rd at 6:00pm" data-toast-close>Show Toast</button>
            """
          },
          %{
            title: "Loading, then the result",
            heex: ~S"""
            <%!-- the same id turns the loading toast into its result --%>
            push_toast(socket, "Uploading report.pdf…", id: "upload", type: :loading)
            push_toast(socket, "report.pdf uploaded", id: "upload", type: :success)
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast-promise="Report">Upload report</button>
            """
          },
          %{
            title: "Invert",
            heex: ~S"""
            <%!-- dark toasts on a light page, light on a dark one --%>
            <.toaster invert />

            push_toast(socket, "Event has been created", invert: true)
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Sunday, December 03, 2023 at 9:00 AM" data-toast-action="Undo" data-toast-invert>Show Toast</button>
            """
          },
          %{
            title: "Custom icon",
            heex: ~S"""
            <%!-- one toast: a heroicon class, or false for none --%>
            push_toast(socket, "Draft saved", icon: "hero-cloud-arrow-up")

            <%!-- every toast of a type --%>
            <.toaster>
              <:success_icon><.icon name="hero-check-badge" class="size-4" /></:success_icon>
            </.toaster>
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" data-toast="Draft saved" data-toast-description="Synced to your workspace" data-toast-icon="hero-cloud-arrow-up">Show Toast</button>
            """
          },
          %{
            title: "Headless",
            heex: ~S"""
            <%!-- JS only: your markup, with the stack, timers and swipe but no toast chrome --%>
            import { toast } from "shadcn_daisyui"

            toast.custom((id) => {
              const card = document.querySelector("#release-toast").content.firstElementChild.cloneNode(true)
              card.querySelector("[data-close]").addEventListener("click", () => toast.dismiss(id))
              return card
            })
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast-custom into toast.custom().
                 In your app call toast.custom() from JS (HEEx tab). -->
            <button class="btn btn-outline" data-toast-custom="release-toast">Show Toast</button>
            <template id="release-toast">
              <div class="card w-89 max-w-full flex-row items-center gap-3 p-4 shadow-lg">
                <span class="hero-sparkles size-5 shrink-0 text-muted-foreground" aria-hidden="true"></span>
                <div class="min-w-0 flex-1">
                  <p class="text-sm font-medium">Version 2.4 is out</p>
                  <p class="text-sm text-muted-foreground">Faster search and offline drafts.</p>
                </div>
                <button class="btn btn-sm btn-outline" data-close>Close</button>
              </div>
            </template>
            """
          },
          %{
            title: "Over an open sheet",
            heex: ~S"""
            <%!-- nothing to configure: toasts and flashes follow into the open
                 sheet / dialog / drawer / command palette, above its backdrop --%>
            <.sheet id="edit-profile">
              <:trigger><.button variant="outline">Open sheet</.button></:trigger>
              <:title>Edit profile</:title>
              <.button phx-click="save">Save changes</.button>
            </.sheet>

            def handle_event("save", _params, socket) do
              {:noreply,
               socket
               |> put_flash(:info, "Profile saved")
               |> push_toast("Event has been created", action: %{label: "Undo", event: "undo"})}
            end
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app call toast() from JS, or push_toast/2 from LiveView (HEEx tab). -->
            <button class="btn btn-outline" commandfor="toast_sheet" command="show-modal">Open sheet</button>
            <dialog id="toast_sheet" class="sheet">
              <button
                class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                aria-label="Close"
                commandfor="toast_sheet"
                command="close"
              >
                <span class="hero-x-mark size-4" aria-hidden="true"></span>
              </button>
              <h3 class="text-lg font-semibold">Edit profile</h3>
              <p class="mt-1 text-sm text-muted-foreground">
                The toast shows above the sheet and its backdrop. Its buttons work and focus stays here; Esc closes the sheet.
              </p>
              <div class="mt-5 flex flex-wrap gap-3">
                <button class="btn btn-primary" data-toast="Profile saved" data-toast-type="success">Save changes</button>
                <button class="btn btn-outline" data-toast="Event has been created" data-toast-description="Sunday, December 03, 2023 at 9:00 AM" data-toast-action="Undo">Show toast</button>
                <button class="btn btn-outline" data-toast="Could not save the profile" data-toast-type="error">Show error</button>
              </div>
            </dialog>
            """
          },
          %{
            title: "After a deploy",
            about: [
              "A page opened before a deploy keeps its old CSS and JS, and looks broken once LiveView sends it the new markup. `mix shadcn_daisyui.install` (or `mix shadcn_daisyui.upgrade`, in an app installed earlier) adds `on_mount ShadcnDaisyui.NewVersion` to your app's `live_view` macro, so every LiveView runs it; without the installer, add that line or list the hook in every live session's `on_mount`. When a page connects with old assets, it shows this toast, and Reload loads the page again in full. It never reloads by itself, because someone may be partway through a form.",
              "It checks the `phx-track-static` assets in the root layout against the cache manifest production has (`mix phx.digest`, `cache_static_manifest` on the endpoint), so in development no toast shows. To see it locally, set `cache_static_manifest_latest` on the endpoint in `config/dev.exs` and add a tracked `<link>` with an old name (HEEx tab). Elsewhere, a toast button reloads the page with `reload: true`."
            ],
            heex: ~S"""
            # lib/my_app_web.ex: every LiveView (the installer adds it)
            def live_view do
              quote do
                use Phoenix.LiveView

                # after a deploy, a page opened earlier offers a reload (no toast in dev)
                on_mount ShadcnDaisyui.NewVersion

                unquote(html_helpers())
              end
            end

            # or router.ex: every live session
            live_session :default, on_mount: [MyAppWeb.Auth, ShadcnDaisyui.NewVersion] do
              live "/orders", OrderLive.Index
            end

            # or with the app's name in the title
            live_session :default,
              on_mount: [{ShadcnDaisyui.NewVersion, title: "Acme was updated"}] do

            <%!-- root.html.heex: the assets it checks (Phoenix generates them) --%>
            <link phx-track-static rel="stylesheet" href={~p"/assets/css/app.css"} />
            <script defer phx-track-static type="text/javascript" src={~p"/assets/js/app.js"}></script>

            # to try it locally: config/dev.exs (remove afterwards) …
            config :my_app, MyAppWeb.Endpoint,
              cache_static_manifest_latest: %{
                "assets/css/app.css" => "assets/css/app-new.css",
                "assets/js/app.js" => "assets/js/app-new.js"
              }

            <%!-- … and a tracked asset with an old name in root.html.heex --%>
            <link phx-track-static rel="stylesheet" href="/assets/css/app-old.css" />

            # a Reload button on any toast (JS: action: { label: "Reload", reload: true })
            push_toast(socket, "Settings changed", action: %{label: "Reload", reload: true})
            """,
            code: ~S"""
            <!-- docs site only: a delegated listener turns data-toast* into toast() calls.
                 In your app the hook sends it (HEEx tab); Reload here reloads this page. -->
            <button class="btn btn-outline" data-toast="A new version is available" data-toast-description="Reload the page to get it." data-toast-reload="Reload" data-toast-close data-toast-sticky>Show Toast</button>
            """
          }
        ]
      },

      # ===================== MORE PRIMITIVES =====================
      %{
        slug: "button-group",
        title: "Button Group",
        description: "A set of buttons joined into a single segmented control.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="join">
              <button class="join-item btn btn-outline">Years</button>
              <button class="join-item btn btn-outline">Months</button>
              <button class="join-item btn btn-outline">Days</button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "toggle",
        title: "Toggle",
        description: "A two-state button that can be on or off.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="flex flex-wrap items-center gap-3">
              <label class="btn btn-outline btn-square">
                <input type="checkbox" class="hidden" aria-label="Bold" /><span class="font-bold">B</span>
              </label>
              <label class="btn btn-outline gap-2">
                <input type="checkbox" class="hidden" aria-label="Bookmark" />
                <span class="hero-star size-4" aria-hidden="true"></span> Bookmark
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "toggle-group",
        title: "Toggle Group",
        description: "A set of two-state buttons that can be toggled together.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="join">
              <label class="join-item btn btn-outline btn-square has-[:checked]:bg-accent has-[:checked]:text-accent-foreground">
                <input type="checkbox" class="hidden" aria-label="Bold" />
                <span class="font-bold">B</span>
              </label>
              <label class="join-item btn btn-outline btn-square has-[:checked]:bg-accent has-[:checked]:text-accent-foreground">
                <input type="checkbox" class="hidden" aria-label="Italic" checked />
                <span class="italic">I</span>
              </label>
              <label class="join-item btn btn-outline btn-square has-[:checked]:bg-accent has-[:checked]:text-accent-foreground">
                <input type="checkbox" class="hidden" aria-label="Underline" />
                <span class="underline">U</span>
              </label>
            </div>
            """
          }
        ]
      },
      %{
        slug: "input-group",
        title: "Input Group",
        description: "An input with attached addons or actions.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="join">
              <span class="join-item btn btn-outline pointer-events-none">https://</span>
              <input class="join-item input" placeholder="example.com" />
              <button class="join-item btn btn-primary">Copy</button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "navigation-menu",
        title: "Navigation Menu",
        description: "A horizontal menu with rich dropdown panels.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <nav class="flex flex-wrap items-center gap-1">
              <div class="dropdown dropdown-hover">
                <div tabindex="0" role="button" class="btn btn-ghost btn-sm gap-1">
                  Getting started <span class="hero-chevron-down size-4" aria-hidden="true"></span>
                </div>
                <div tabindex="0" class="dropdown-content z-50 mt-1.5 w-80 p-2">
                  <a class="block rounded-md p-3 hover:bg-accent">
                    <div class="text-sm font-medium">Introduction</div>
                    <p class="mt-0.5 text-sm text-muted-foreground">Components styled to match shadcn/ui.</p>
                  </a>
                  <a class="block rounded-md p-3 hover:bg-accent">
                    <div class="text-sm font-medium">Installation</div>
                    <p class="mt-0.5 text-sm text-muted-foreground">Add the theme to your project.</p>
                  </a>
                </div>
              </div>
              <div class="dropdown dropdown-hover">
                <div tabindex="0" role="button" class="btn btn-ghost btn-sm gap-1">
                  Components <span class="hero-chevron-down size-4" aria-hidden="true"></span>
                </div>
                <div tabindex="0" class="dropdown-content z-50 mt-1.5 grid w-[26rem] grid-cols-2 gap-1 p-2">
                  <a class="rounded-md p-2 hover:bg-accent">
                    <div class="text-sm font-medium">Alert Dialog</div>
                    <p class="text-xs text-muted-foreground">Modal confirmation.</p>
                  </a>
                  <a class="rounded-md p-2 hover:bg-accent">
                    <div class="text-sm font-medium">Hover Card</div>
                    <p class="text-xs text-muted-foreground">Preview on hover.</p>
                  </a>
                  <a class="rounded-md p-2 hover:bg-accent">
                    <div class="text-sm font-medium">Progress</div>
                    <p class="text-xs text-muted-foreground">Loading indicator.</p>
                  </a>
                  <a class="rounded-md p-2 hover:bg-accent">
                    <div class="text-sm font-medium">Tabs</div>
                    <p class="text-xs text-muted-foreground">Layered sections.</p>
                  </a>
                </div>
              </div>
              <a class="btn btn-ghost btn-sm">Documentation</a>
            </nav>
            """
          }
        ]
      },
      %{
        slug: "hover-card",
        title: "Hover Card",
        description: "A card of preview content shown on hover.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="dropdown dropdown-hover">
              <div tabindex="0" role="button" class="link link-primary">@shadcn</div>
              <div tabindex="0" class="dropdown-content z-50 mt-2 w-72 p-4">
                <div class="flex items-start gap-3">
                  <div class="avatar avatar-placeholder shrink-0">
                    <div class="size-12 rounded-full"><span>SC</span></div>
                  </div>
                  <div class="space-y-1">
                    <p class="text-sm font-semibold">@shadcn</p>
                    <p class="text-sm text-muted-foreground">The library you copy into your app. Joined December 2021.</p>
                  </div>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "sheet",
        title: "Sheet",
        description: "A panel that slides in from the edge of the screen.",
        guidance: %{
          use_when: [
            "Detail/edit panels that keep the page visible behind (record preview, filters)",
            "Secondary settings reachable from a list"
          ],
          avoid_when: [
            "Blocking confirmations - use dialog",
            "Primary navigation on compact - that's the dock's job"
          ],
          sizing:
            "75% wide on phones; from sm, size sets the width (sm 20rem, default 24rem, lg 32rem, xl 40rem), capped at 90vw. A width class overrides it. Header and :footer stay put; only the body scrolls.",
          responsive: "On compact, side sheets become bottom drawers (more thumb-reachable).",
          ios:
            ".sheet with .medium/.large detents; swipe-down to dismiss, confirm if input would be lost."
        },
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.sheet id="edit-profile">
              <:trigger><.button variant="outline">Open sheet →</.button></:trigger>
              <:title>Edit profile</:title>
              <:description>Make changes to your profile here. Click save when you're done.</:description>
              <.input field={@form[:name]} label="Name" />
              <.input field={@form[:username]} label="Username" />
              <:footer>
                <.button variant="outline" phx-click={hide_modal("edit-profile")}>Cancel</.button>
                <.button class="ml-auto" phx-click="save">Save changes</.button>
              </:footer>
            </.sheet>
            """,
            code: ~S"""
            <button class="btn btn-outline" commandfor="sheet_dialog" command="show-modal">
              Open sheet →
            </button>
            <dialog id="sheet_dialog" class="sheet">
              <div class="sheet-header">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_dialog"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="sheet-title text-lg font-semibold">Edit profile</h3>
                <p class="text-sm text-muted-foreground">
                  Make changes to your profile here. Click save when you're done.
                </p>
              </div>
              <div class="sheet-body">
                <div class="space-y-4">
                  <label class="block space-y-1.5">
                    <span class="text-sm font-medium">Name</span>
                    <input class="input w-full" value="Jane Doe" />
                  </label>
                  <label class="block space-y-1.5">
                    <span class="text-sm font-medium">Username</span>
                    <input class="input w-full" value="@jane" />
                  </label>
                </div>
              </div>
              <div class="sheet-footer">
                <button class="btn btn-outline" commandfor="sheet_dialog" command="close">Cancel</button>
                <button class="btn btn-primary ml-auto" commandfor="sheet_dialog" command="close">Save changes</button>
              </div>
            </dialog>
            """
          },
          %{
            title: "Filters (pinned header and footer)",
            heex: ~S"""
            <%!-- only the body scrolls; a line shows under the header / above the
                 footer while content is scrolled under it --%>
            <.sheet id="issue-filters">
              <:trigger><.button variant="outline">Filters</.button></:trigger>
              <:title>Filters</:title>
              <:description>Narrow the issue list.</:description>
              <:header>
                <.input type="search" name="q" value={@q} placeholder="Search filters…" />
              </:header>
              <.form for={@filters} id="issue-filter-form" phx-change="filter" class="space-y-6">
                <fieldset class="space-y-3">
                  <legend class="mb-3 text-sm font-medium">Status</legend>
                  <.input field={@filters[:backlog]} type="checkbox" label="Backlog" />
                  <.input field={@filters[:todo]} type="checkbox" label="Todo" />
                  …
                </fieldset>
                …more groups…
              </.form>
              <:footer>
                <.button variant="ghost" phx-click="clear_filters">Clear all</.button>
                <%!-- takes the remaining width on phones --%>
                <.button class="ml-auto grow sm:grow-0" phx-click={hide_modal("issue-filters")}>
                  Show {@count} results
                </.button>
              </:footer>
            </.sheet>
            """,
            code: ~S"""
            <button class="btn btn-outline" commandfor="sheet_filters" command="show-modal">Filters</button>
            <dialog id="sheet_filters" class="sheet">
              <div class="sheet-header">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_filters"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="sheet-title text-lg font-semibold">Filters</h3>
                <p class="text-sm text-muted-foreground">Narrow the issue list.</p>
                <div class="sheet-header-content">
                  <input type="search" class="input w-full" placeholder="Search filters…" aria-label="Search filters" />
                </div>
              </div>
              <div class="sheet-body">
                <form id="sheet_filters_form" class="space-y-6">
                  <fieldset class="space-y-3">
                    <legend class="mb-3 text-sm font-medium">Status</legend>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="Backlog" /> Backlog
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="Todo" /> Todo
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="In progress" /> In progress
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="In review" /> In review
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="Done" /> Done
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="status[]" value="Canceled" /> Canceled
                    </label>
                  </fieldset>
                  <fieldset class="space-y-3">
                    <legend class="mb-3 text-sm font-medium">Priority</legend>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="priority[]" value="Urgent" /> Urgent
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="priority[]" value="High" /> High
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="priority[]" value="Medium" /> Medium
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="priority[]" value="Low" /> Low
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="priority[]" value="No priority" /> No priority
                    </label>
                  </fieldset>
                  <fieldset class="space-y-3">
                    <legend class="mb-3 text-sm font-medium">Assignee</legend>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="Olivia Martin" /> Olivia Martin
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="Jackson Lee" /> Jackson Lee
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="Isabella Nguyen" /> Isabella Nguyen
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="William Kim" /> William Kim
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="Sofia Davis" /> Sofia Davis
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="assignee[]" value="Liam Johnson" /> Liam Johnson
                    </label>
                  </fieldset>
                  <fieldset class="space-y-3">
                    <legend class="mb-3 text-sm font-medium">Labels</legend>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Bug" /> Bug
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Feature" /> Feature
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Documentation" /> Documentation
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Design" /> Design
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Performance" /> Performance
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Security" /> Security
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="labels[]" value="Accessibility" /> Accessibility
                    </label>
                  </fieldset>
                  <fieldset class="space-y-3">
                    <legend class="mb-3 text-sm font-medium">Project</legend>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="project[]" value="Website" /> Website
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="project[]" value="Mobile app" /> Mobile app
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="project[]" value="API" /> API
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="project[]" value="Billing" /> Billing
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                      <input type="checkbox" class="checkbox" name="project[]" value="Onboarding" /> Onboarding
                    </label>
                  </fieldset>
                </form>
              </div>
              <div class="sheet-footer">
                <button type="reset" form="sheet_filters_form" class="btn btn-ghost">Clear all</button>
                <button class="btn btn-primary ml-auto grow sm:grow-0" commandfor="sheet_filters" command="close">
                  Show 24 results
                </button>
              </div>
            </dialog>
            """
          },
          %{
            title: "Sizes",
            heex: ~S"""
            <%!-- size="sm|default|lg|xl": 20/24/32/40rem from sm, 75% on phones, max 90vw --%>
            <.sheet id="filters" size="lg">
              <:trigger><.button variant="outline">Filters</.button></:trigger>
              <:title>Filters</:title>
              …
            </.sheet>

            <%!-- or set the width yourself; a width class beats the size --%>
            <.sheet id="details" class="sm:w-[28rem]">…</.sheet>
            <.sheet id="preview" class="[--sheet-width:28rem]">…</.sheet>
            """,
            code: ~S"""
            <div class="flex flex-wrap gap-3">
              <button class="btn btn-outline" commandfor="sheet_size_sm" command="show-modal">sm</button>
              <dialog id="sheet_size_sm" class="sheet sheet-sm">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_size_sm"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="text-lg font-semibold">Small sheet</h3>
                <p class="mt-1 text-sm text-muted-foreground">20rem from sm, 75% on phones.</p>
              </dialog>
              <button class="btn btn-outline" commandfor="sheet_size_default" command="show-modal">default</button>
              <dialog id="sheet_size_default" class="sheet">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_size_default"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="text-lg font-semibold">Default sheet</h3>
                <p class="mt-1 text-sm text-muted-foreground">24rem from sm, 75% on phones.</p>
              </dialog>
              <button class="btn btn-outline" commandfor="sheet_size_lg" command="show-modal">lg</button>
              <dialog id="sheet_size_lg" class="sheet sheet-lg">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_size_lg"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="text-lg font-semibold">Large sheet</h3>
                <p class="mt-1 text-sm text-muted-foreground">32rem from sm, 75% on phones.</p>
              </dialog>
              <button class="btn btn-outline" commandfor="sheet_size_xl" command="show-modal">xl</button>
              <dialog id="sheet_size_xl" class="sheet sheet-xl">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_size_xl"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="text-lg font-semibold">Extra-large sheet</h3>
                <p class="mt-1 text-sm text-muted-foreground">40rem from sm, capped at 90vw.</p>
              </dialog>
              <button class="btn btn-outline" commandfor="sheet_size_custom" command="show-modal">sm:w-[28rem]</button>
              <dialog id="sheet_size_custom" class="sheet sm:w-[28rem]">
                <button
                  class="btn btn-ghost btn-square btn-sm absolute right-3 top-3"
                  aria-label="Close"
                  commandfor="sheet_size_custom"
                  command="close"
                >
                  <span class="hero-x-mark size-4" aria-hidden="true"></span>
                </button>
                <h3 class="text-lg font-semibold">Custom width</h3>
                <p class="mt-1 text-sm text-muted-foreground">Any width class overrides the size.</p>
              </dialog>
            </div>
            """
          }
        ]
      },
      %{
        slug: "sidebar",
        title: "Sidebar",
        description: "An app navigation sidebar layout.",
        notes:
          "A plain sidebar layout. A signed-in app's shell (the collapsible sidebar, the phone dock and More sheet, search, the account menu and one scroll region) is <.app_shell>: see the App shell guide (/docs/app-shell).",
        guidance: %{
          use_when: [
            "Primary navigation on expanded screens (≥ 1024px) with grouped sections",
            "Apps with more destinations than a dock can hold"
          ],
          avoid_when: [
            "Compact screens - use the bottom dock; the sidebar hides below lg",
            "A handful of peer views within one page - use tabs"
          ],
          sizing:
            "15rem (240px) wide; items are text-sm rows with rounded-md and bg-muted when active.",
          responsive:
            "Pair with a mobile picker or dock below lg - the same destinations, same order, same labels.",
          ios:
            "NavigationSplitView sidebar on iPad regular width; it collapses to a stack on compact."
        },
        examples: [
          %{
            title: "Default",
            center: false,
            heex: ~S"""
            <.sidebar_layout>
              <:sidebar>
                <.sidebar_group title="Platform">
                  <:item navigate={~p"/"} active>Dashboard</:item>
                  <:item navigate={~p"/projects"}>Projects</:item>
                  <:item navigate={~p"/team"}>Team</:item>
                  <:item navigate={~p"/settings"}>Settings</:item>
                </.sidebar_group>
              </:sidebar>
              Main content area
            </.sidebar_layout>
            """,
            code: ~S"""
            <div class="flex h-64 overflow-hidden rounded-xl border border-base-300">
              <aside class="w-56 border-r border-base-300 bg-base-100 p-2">
                <ul class="menu w-full">
                  <li class="menu-title">Platform</li>
                  <li><a class="menu-active">Dashboard</a></li>
                  <li><a>Projects</a></li>
                  <li><a>Team</a></li>
                  <li><a>Settings</a></li>
                </ul>
              </aside>
              <div class="flex-1 p-6 text-sm text-muted-foreground">Main content area</div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "field",
        title: "Field",
        description: "A grouped set of related form controls.",
        guidance: %{
          use_when: [
            "A control needs a description line under its label",
            "Composing custom controls with correct label/aria wiring"
          ],
          avoid_when: [
            "Plain labeled inputs - <.input field={...}> already wires everything",
            "Visual grouping without form semantics - use a card or fieldset"
          ],
          sizing:
            "Label, control, description, errors stack with 6-8px gaps; field blocks 16px apart.",
          responsive: "Same stacked layout at every width.",
          ios:
            "Form Section with footer text as the description; errors below the row in sdDestructive."
        },
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.field field={@form[:email]} label="Email" description="We never share it.">
              <.input field={@form[:email]} type="email" />
            </.field>
            """,
            code: ~S"""
            <fieldset class="w-full max-w-sm space-y-1.5 rounded-lg border border-base-300 p-4">
              <legend class="px-1 text-sm font-medium">Notifications</legend>
              <label class="flex items-center gap-2 text-sm">
                <input type="checkbox" class="checkbox" checked /> Email
              </label>
              <label class="flex items-center gap-2 text-sm">
                <input type="checkbox" class="checkbox" /> SMS
              </label>
              <p class="text-xs text-muted-foreground">Choose how you want to be notified.</p>
            </fieldset>
            """
          }
        ]
      },
      %{
        slug: "aspect-ratio",
        title: "Aspect Ratio",
        description: "Constrains content to a fixed width/height ratio.",
        examples: [
          %{
            title: "16 / 9",
            code: ~S"""
            <div class="w-full max-w-sm space-y-1.5">
              <p class="text-sm font-medium">Aspect ratio (16:9)</p>
              <div class="flex aspect-video items-center justify-center rounded-lg bg-muted text-sm text-muted-foreground">
                16 / 9
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "scroll-area",
        title: "Scroll Area",
        description: "A scrollable region with a fixed height.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="w-full max-w-sm space-y-1.5">
              <p class="text-sm font-medium">Scroll area</p>
              <div class="h-32 overflow-y-auto rounded-lg border border-base-300 p-4 text-sm">
                <p class="border-b border-base-200 py-1">Item 1</p>
                <p class="border-b border-base-200 py-1">Item 2</p>
                <p class="border-b border-base-200 py-1">Item 3</p>
                <p class="border-b border-base-200 py-1">Item 4</p>
                <p class="border-b border-base-200 py-1">Item 5</p>
                <p class="border-b border-base-200 py-1">Item 6</p>
                <p class="border-b border-base-200 py-1">Item 7</p>
                <p class="border-b border-base-200 py-1">Item 8</p>
                <p class="py-1">Item 9</p>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "typography",
        title: "Typography",
        description: "Styles for headings, prose, lists, and inline code.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <article class="space-y-4">
              <h1 class="text-3xl font-bold tracking-tight">The Joke Tax Chronicles</h1>
              <p class="leading-7 text-muted-foreground">
                Once upon a time, in a far-off land, there was a very lazy king who spent all day on his throne.
              </p>
              <h2 class="border-b border-base-300 pb-2 text-xl font-semibold tracking-tight">The King's Plan</h2>
              <p class="leading-7">
                The king thought long and hard, and finally came up with
                <a class="link link-primary">a brilliant plan</a>: he would tax the jokes in the kingdom.
              </p>
              <blockquote class="border-l-2 border-base-300 pl-4 italic text-muted-foreground">
                "After all," he said, "everyone enjoys a good joke, so it's only fair that they should pay for the privilege."
              </blockquote>
              <ul class="list-disc space-y-1 pl-6 text-sm">
                <li>1st level of puns: 5 gold coins</li>
                <li>2nd level of jokes: 10 gold coins</li>
                <li>3rd level of one-liners: 20 gold coins</li>
              </ul>
              <p class="text-sm">
                Install with <code class="rounded bg-muted px-1.5 py-0.5 font-mono text-sm">npm i shadcn-daisyui</code>.
              </p>
            </article>
            """
          }
        ]
      },
      %{
        slug: "collapsible",
        title: "Collapsible",
        description: "A single expandable/collapsible section.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="card w-full">
              <div class="card-body py-1">
                <div class="collapse collapse-arrow">
                  <input type="checkbox" />
                  <div class="collapse-title font-medium">@shadcn starred 3 repositories</div>
                  <div class="collapse-content space-y-2 text-sm text-muted-foreground">
                    <div class="rounded-md border border-base-300 px-3 py-2">@radix-ui/primitives</div>
                    <div class="rounded-md border border-base-300 px-3 py-2">@radix-ui/colors</div>
                  </div>
                </div>
              </div>
            </div>
            """
          }
        ]
      },

      # ===================== INTERACTIVE =====================
      %{
        slug: "combobox",
        title: "Combobox",
        description: "An input with a searchable, filterable list of options.",
        guidance: %{
          use_when: [
            "Choosing one option from a long list (> ~10: users, tags, locations)",
            "Lists where typing-to-filter beats scrolling"
          ],
          avoid_when: [
            "Short lists - native select or radio-group is faster and more accessible",
            "Free text that merely suggests - use an input with a datalist pattern"
          ],
          sizing:
            "Trigger matches input metrics (h-9, text-sm); listbox is rounded-lg with shadow-sm.",
          responsive:
            "On compact, the option list should be generous (full-width, comfortable rows ≥ 44px).",
          ios: "A searchable list pushed or presented as a sheet - not a tiny inline dropdown."
        },
        hook: true,
        notes:
          "Form-bind with field={@form[:x]} (or name + value); phx-change fires on each pick, and the search box never triggers it. Add multiple for checkbox rows with counts and Clear (the faceted filter) - see Multi Select. Add create to let people add a value the list lacks: text no option label matches exactly (case and spaces ignored) shows a last Add \"…\" row (create_label, create_max default 80). Choosing it selects and posts the trimmed text; on_create also pushes %{\"id\" => id, \"value\" => text} so the app can save the option and re-render the slots. <:action icon phx-click> ends the list with a pinned row that runs an action instead of choosing a value (Manage labels opening a dialog) - see Multi Select.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.combobox id="framework" placeholder="Select framework…">
              <:option value="Next.js">Next.js</:option>
              <:option value="SvelteKit">SvelteKit</:option>
              <:option value="Nuxt.js">Nuxt.js</:option>
              <:option value="Remix">Remix</:option>
              <:option value="Astro">Astro</:option>
              <:option value="Phoenix">Phoenix</:option>
            </.combobox>
            """,
            code: ~S"""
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
            """
          },
          %{
            title: "Creatable (add a value)",
            heex: ~S"""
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
            """,
            code: ~S"""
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
            """
          }
        ]
      },
      %{
        slug: "command",
        title: "Command",
        description: "A command palette for fast keyboard-driven actions.",
        hook: true,
        notes:
          "Opens with ⌘K (Ctrl+K), which also closes it; shortcut=\"j\" picks another letter and shortcut={nil} none (every palette on the page but one). Opening it closes any other open dialog. Items run phx-click, or go somewhere: navigate / patch / href, or form + name + value (submits that form). label is the dialog's accessible name. The hook drops its key listener when LiveView removes it. The app shell's search is one (/docs/app-shell). icon sets the search row's heroicon (default \"hero-magnifying-glass\"; any class <.icon name> takes, -solid/-mini/-micro too; icon={nil} for none) - write it out in full so Tailwind's heroicons plugin generates it. Server search (on_search=\"event\"): the hook stops filtering and pushes the typed text, debounced (search_debounce, 250ms), as %{\"id\" => id, \"query\" => text}; the LiveView renders its results as the items and echoes the text they answer as query={@query} - results count only while it matches the input, so a reply to older text never shows as current. <:hint> shows before anything is typed, a spinner and aria-busy while the reply is pending (what was on screen stays, dimmed), <:empty> once the server has answered with nothing; each answer's count is announced politely. Opening clears the input and pushes an empty search. phx-target={@myself} sends the search and the items' phx-click to a LiveComponent. Opt-in item attributes: description (a muted second line), confirm (data-confirm; closes only once accepted), values (phx-value-*), disabled. A LiveView demo is at /lab/command-search when running the docs app.",
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.command id="commands">
              <:trigger_label>Search commands…</:trigger_label>
              <:item group="Suggestions" icon="hero-calendar">Calendar</:item>
              <:item group="Suggestions" icon="hero-face-smile">Search Emoji</:item>
              <:item group="Suggestions" icon="hero-calculator">Calculator</:item>
              <:item group="Settings" icon="hero-user" shortcut="⌘P">Profile</:item>
              <:item group="Settings" icon="hero-cog-6-tooth" shortcut="⌘S">Settings</:item>
            </.command>
            """,
            code: ~S"""
            <button class="btn btn-outline w-64 justify-between" commandfor="command_dialog" command="show-modal">
              <span class="text-muted-foreground">Search commands…</span>
              <kbd class="kbd">⌘K</kbd>
            </button>
            <dialog id="command_dialog" data-command class="command-dialog">
              <div class="flex items-center gap-2 border-b border-base-300 px-3">
                <span class="hero-magnifying-glass size-4 opacity-50" aria-hidden="true"></span>
                <input data-command-search class="h-11 w-full bg-transparent text-sm outline-none" placeholder="Type a command or search…" />
              </div>
              <ul data-command-list class="max-h-80 overflow-auto p-1">
                <li class="command-group-label" data-group>Suggestions</li>
                <li><button type="button" class="command-item" data-command-item><span class="hero-calendar size-4" aria-hidden="true"></span> Calendar</button></li>
                <li><button type="button" class="command-item" data-command-item><span class="hero-face-smile size-4" aria-hidden="true"></span> Search Emoji</button></li>
                <li><button type="button" class="command-item" data-command-item><span class="hero-calculator size-4" aria-hidden="true"></span> Calculator</button></li>
                <li class="command-group-label" data-group>Settings</li>
                <li><button type="button" class="command-item" data-command-item><span class="hero-user size-4" aria-hidden="true"></span> Profile <span class="ml-auto text-xs text-muted-foreground">⌘P</span></button></li>
                <li><button type="button" class="command-item" data-command-item><span class="hero-cog-6-tooth size-4" aria-hidden="true"></span> Settings <span class="ml-auto text-xs text-muted-foreground">⌘S</span></button></li>
              </ul>
              <p data-command-empty class="hidden p-6 text-center text-sm text-muted-foreground">No results found.</p>
            </dialog>
            """
          },
          %{
            title: "Server search",
            heex: ~S"""
            <.command
              id="find-person"
              label="Add person"
              placeholder="Name or email"
              icon="hero-user-plus"
              shortcut={nil}
              on_search="search_people"
              query={@query}
            >
              <:trigger_label>Add person…</:trigger_label>
              <:hint>Type a name or email.</:hint>
              <:empty>No one matches "{@query}".</:empty>
              <:item
                :for={person <- @results}
                id={"person-#{person.id}"}
                icon="hero-user"
                description={person.email}
                phx-click="add"
                values={%{id: person.id}}
                confirm={person.removed && "Add #{person.name} back? They start with no roles."}
              >
                {person.name}
              </:item>
            </.command>

            # in the LiveView: answer the latest text, and echo it
            def handle_event("search_people", %{"query" => query}, socket) do
              {:noreply, assign(socket, query: query, results: People.search(query))}
            end
            """,
            code: ~S"""
            <button class="btn btn-outline w-64 justify-between" commandfor="command_people" command="show-modal">
              <span class="text-muted-foreground">Add person…</span>
            </button>
            <dialog id="command_people" data-command data-shortcut="" data-on-search data-search-debounce="250" aria-label="Add person" class="command-dialog">
              <div class="flex items-center gap-2 border-b border-base-300 px-3">
                <span class="hero-user-plus size-4 opacity-50" aria-hidden="true"></span>
                <input data-command-search autocomplete="off" aria-label="Name or email" class="h-11 w-full bg-transparent text-sm outline-none" placeholder="Name or email" />
                <span data-command-spinner class="loading loading-spinner loading-xs hidden shrink-0 opacity-50" aria-hidden="true"></span>
              </div>
              <ul data-command-list class="max-h-80 overflow-auto p-1"></ul>
              <p data-command-hint class="p-6 text-center text-sm text-muted-foreground">Type a name or email.</p>
              <p data-command-empty class="hidden p-6 text-center text-sm text-muted-foreground">No results found.</p>
              <div data-command-status role="status" class="sr-only"></div>
            </dialog>
            """
          }
        ]
      },
      %{
        slug: "context-menu",
        title: "Context Menu",
        description: "A menu shown on right-click.",
        hook: true,
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div id="demo-context-menu" phx-hook="ShadcnContextMenu" data-context-menu-trigger class="flex h-32 w-full max-w-sm items-center justify-center rounded-lg border border-dashed border-base-300 text-sm text-muted-foreground">
              Right-click here
            </div>
            <ul data-context-menu class="context-menu hidden">
              <li><button type="button">Back <span class="text-xs text-muted-foreground">⌘[</span></button></li>
              <li><button type="button">Forward <span class="text-xs text-muted-foreground">⌘]</span></button></li>
              <li><button type="button">Reload <span class="text-xs text-muted-foreground">⌘R</span></button></li>
              <li><button type="button" class="text-destructive">Delete</button></li>
            </ul>
            """
          }
        ]
      },
      %{
        slug: "calendar",
        title: "Calendar",
        description: "A date-selection calendar.",
        hook: true,
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.calendar id="cal" />
            """,
            code: ~S"""
            <div class="card w-fit">
              <div class="card-body"><div data-calendar></div></div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "date-picker",
        title: "Date Picker",
        description:
          "A popover calendar for picking a single date, bound to a form as an ISO date.",
        hook: true,
        props: [
          %{name: "id", type: "string (required)", default: "-"},
          %{name: "field", type: "Phoenix.HTML.FormField", default: "nil"},
          %{name: "name / value", type: "string / Date | ISO string", default: "nil"},
          %{name: "min / max", type: "Date | ISO string", default: "nil"},
          %{name: "clearable", type: "boolean", default: "true"},
          %{name: "placeholder", type: "string", default: ~s("Pick a date")},
          %{name: "full_width", type: "boolean", default: "false"},
          %{name: "disabled", type: "boolean", default: "false"},
          %{name: "aria-label / aria-labelledby", type: "string", default: "nil"}
        ],
        notes:
          "Bind it with field (or name + value): the hidden input carries an ISO date (YYYY-MM-DD), which an Ecto :date field casts, and every pick dispatches input + change, so phx-change fires. A bound picker has Clear in its popover, which posts \"\" (clearable={false} drops it). min / max disable the days outside them. The open popover and label survive LiveView patches; a changed server value wins. A date-change event with { value } bubbles from the root. In an edit form use Date Field (<.date_field>). For a form-bound range with preset ranges, see Date Range Picker (start_name / end_name, :preset slots). Esc closes either popover.",
        examples: [
          %{
            title: "Single & range",
            heex: ~S"""
            <.date_picker id="date" placeholder="Pick a date" />
            <.date_range id="range" placeholder="Pick a date range" />
            """,
            code: ~S"""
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
            """
          },
          %{
            title: "Form (full width, clearable)",
            heex: ~S"""
            <.form for={@form} id="task-form" phx-change="validate" class="w-full max-w-sm space-y-2">
              <.label for={@form[:due_on].id}>Due</.label>
              <.date_picker id="due-on" field={@form[:due_on]} min={Date.utc_today()} full_width />
            </.form>
            """,
            code: ~S"""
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
            """
          }
        ]
      },
      %{
        slug: "carousel",
        title: "Carousel",
        description: "A slideshow of items with previous/next controls.",
        hook: true,
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.carousel id="gallery">
              <:slide><div class="flex aspect-video w-full items-center justify-center bg-muted text-3xl font-semibold">1</div></:slide>
              <:slide><div class="flex aspect-video w-full items-center justify-center bg-muted text-3xl font-semibold">2</div></:slide>
              <:slide><div class="flex aspect-video w-full items-center justify-center bg-muted text-3xl font-semibold">3</div></:slide>
            </.carousel>
            """,
            code: ~S"""
            <div class="relative w-full max-w-sm px-4">
              <div data-carousel class="carousel w-full rounded-lg">
                <div class="carousel-item w-full">
                  <div class="flex aspect-video w-full items-center justify-center rounded-lg border border-base-300 bg-muted text-3xl font-semibold">1</div>
                </div>
                <div class="carousel-item w-full">
                  <div class="flex aspect-video w-full items-center justify-center rounded-lg border border-base-300 bg-muted text-3xl font-semibold">2</div>
                </div>
                <div class="carousel-item w-full">
                  <div class="flex aspect-video w-full items-center justify-center rounded-lg border border-base-300 bg-muted text-3xl font-semibold">3</div>
                </div>
                <div class="carousel-item w-full">
                  <div class="flex aspect-video w-full items-center justify-center rounded-lg border border-base-300 bg-muted text-3xl font-semibold">4</div>
                </div>
                <div class="carousel-item w-full">
                  <div class="flex aspect-video w-full items-center justify-center rounded-lg border border-base-300 bg-muted text-3xl font-semibold">5</div>
                </div>
              </div>
              <button type="button" data-carousel-prev class="btn btn-outline btn-circle btn-sm absolute left-0 top-1/2 -translate-y-1/2">
                <span class="hero-chevron-left size-4" aria-hidden="true"></span>
              </button>
              <button type="button" data-carousel-next class="btn btn-outline btn-circle btn-sm absolute right-0 top-1/2 -translate-y-1/2">
                <span class="hero-chevron-right size-4" aria-hidden="true"></span>
              </button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "drawer",
        title: "Drawer",
        description: "A panel that slides up from the bottom of the screen.",
        guidance: %{
          use_when: [
            "Touch-first tasks and pickers on compact screens",
            "The compact-screen replacement for side sheets and many dialogs"
          ],
          avoid_when: [
            "Expanded screens - use sheet (side panel) or dialog there",
            "Long forms - navigate to a page"
          ],
          sizing:
            "Up to 85vh; header and :footer stay put and the body scrolls. The footer gets safe-area bottom padding; primary action full-width there.",
          responsive:
            "Drawer on compact ↔ sheet/dialog on expanded - same content, different container.",
          ios:
            "This IS the iOS sheet with detents; use the system presentation, not a custom panel."
        },
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.drawer id="goal">
              <:trigger><.button variant="outline">Open drawer</.button></:trigger>
              <:title>Move goal</:title>
              <:description>Set your daily activity goal.</:description>
              …goal stepper…
              <:footer>
                <.button class="w-full" phx-click="submit_goal">Submit</.button>
              </:footer>
            </.drawer>
            """,
            code: ~S"""
            <button class="btn btn-outline" commandfor="drawer_bottom" command="show-modal">
              Open drawer
            </button>
            <dialog id="drawer_bottom" class="drawer-bottom">
              <div class="drawer-handle" aria-hidden="true"></div>
              <div class="drawer-header">
                <h3 class="text-lg font-semibold">Move goal</h3>
                <p class="text-sm text-muted-foreground">Set your daily activity goal.</p>
              </div>
              <div class="drawer-body">
                <div class="flex items-center justify-center gap-6 py-4">
                  <button class="btn btn-outline btn-circle" aria-label="Decrease">−</button>
                  <span class="text-4xl font-bold tabular-nums">350</span>
                  <button class="btn btn-outline btn-circle" aria-label="Increase">+</button>
                </div>
              </div>
              <div class="drawer-footer">
                <button class="btn btn-primary w-full" commandfor="drawer_bottom" command="close">Submit</button>
              </div>
            </dialog>
            """
          }
        ]
      },
      %{
        slug: "input-otp",
        title: "Input OTP",
        description: "A segmented input for one-time passcodes.",
        hook: true,
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.input_otp id="otp" />
            <.input_otp id="pin" length={4} group={0} />
            """,
            code: ~S"""
            <div data-otp class="flex items-center gap-2">
              <input class="otp-slot" maxlength="1" inputmode="numeric" autocomplete="one-time-code" />
              <input class="otp-slot" maxlength="1" inputmode="numeric" />
              <input class="otp-slot" maxlength="1" inputmode="numeric" />
              <span class="text-muted-foreground">-</span>
              <input class="otp-slot" maxlength="1" inputmode="numeric" />
              <input class="otp-slot" maxlength="1" inputmode="numeric" />
              <input class="otp-slot" maxlength="1" inputmode="numeric" />
            </div>
            """
          }
        ]
      },
      %{
        slug: "resizable",
        title: "Resizable",
        description: "Panels the user can resize by dragging a handle.",
        hook: true,
        examples: [
          %{
            title: "Default",
            heex: ~S"""
            <.resizable id="panes" class="h-44 w-80 max-w-full">
              <:start><span class="font-semibold">One</span></:start>
              <:end_pane><span class="font-semibold">Two</span></:end_pane>
            </.resizable>
            """,
            code: ~S"""
            <div
              id="resizable-demo"
              data-resizable
              class="flex h-44 w-80 max-w-full overflow-hidden rounded-lg border border-base-300 text-sm"
            >
              <div class="resizable-panel flex items-center justify-center" style="width: 50%">
                <span class="font-semibold">One</span>
              </div>
              <div class="resizable-handle" role="separator" aria-orientation="vertical" tabindex="0">
                <div class="resizable-grip"><span class="hero-ellipsis-vertical size-2.5" aria-hidden="true"></span></div>
              </div>
              <div class="resizable-panel flex flex-1 flex-col">
                <div class="flex flex-1 items-center justify-center border-b border-base-300">
                  <span class="font-semibold">Two</span>
                </div>
                <div class="flex flex-1 items-center justify-center">
                  <span class="font-semibold">Three</span>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "menubar",
        title: "Menubar",
        description: "A horizontal bar of dropdown menus, like a desktop app.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="flex w-fit items-center gap-1 rounded-md border border-base-300 bg-base-100 p-1">
              <div class="dropdown">
                <div tabindex="0" role="button" class="btn btn-ghost btn-sm">File</div>
                <ul tabindex="0" class="dropdown-content menu mt-1 w-52">
                  <li><a class="flex justify-between">New Tab <span class="text-xs text-muted-foreground">⌘T</span></a></li>
                  <li><a class="flex justify-between">New Window <span class="text-xs text-muted-foreground">⌘N</span></a></li>
                  <li><a>Share</a></li>
                  <li><a class="flex justify-between">Print <span class="text-xs text-muted-foreground">⌘P</span></a></li>
                </ul>
              </div>
              <div class="dropdown">
                <div tabindex="0" role="button" class="btn btn-ghost btn-sm">Edit</div>
                <ul tabindex="0" class="dropdown-content menu mt-1 w-44">
                  <li><a class="flex justify-between">Undo <span class="text-xs text-muted-foreground">⌘Z</span></a></li>
                  <li><a class="flex justify-between">Redo <span class="text-xs text-muted-foreground">⇧⌘Z</span></a></li>
                  <li><a>Cut</a></li>
                  <li><a>Copy</a></li>
                </ul>
              </div>
              <div class="dropdown">
                <div tabindex="0" role="button" class="btn btn-ghost btn-sm">View</div>
                <ul tabindex="0" class="dropdown-content menu mt-1 w-48">
                  <li><a>Reload</a></li>
                  <li><a>Toggle Fullscreen</a></li>
                  <li><a>Hide Sidebar</a></li>
                </ul>
              </div>
            </div>
            """
          }
        ]
      },
      # ===================== DAISYUI EXTRAS =====================
      %{
        slug: "stat",
        title: "Stat",
        description: "Compact blocks for key metrics.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="stats w-full">
              <div class="stat">
                <div class="stat-title">Total Revenue</div>
                <div class="stat-value">$45,231</div>
                <div class="stat-desc">+20.1% from last month</div>
              </div>
              <div class="stat">
                <div class="stat-title">Subscriptions</div>
                <div class="stat-value">+2,350</div>
                <div class="stat-desc">+180.1% from last month</div>
              </div>
              <div class="stat">
                <div class="stat-title">Active Now</div>
                <div class="stat-value">+573</div>
                <div class="stat-desc">+201 since last hour</div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "steps",
        title: "Steps",
        description: "A horizontal stepper showing progress through a flow.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <ul class="steps w-full">
              <li class="step step-primary">Cart</li>
              <li class="step step-primary">Shipping</li>
              <li class="step">Payment</li>
              <li class="step">Confirm</li>
            </ul>
            """
          }
        ]
      },
      %{
        slug: "timeline",
        title: "Timeline",
        description: "A vertical or horizontal sequence of events.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <ul class="timeline">
              <li>
                <div class="timeline-middle"><span class="hero-check-circle size-4 text-primary" aria-hidden="true"></span></div>
                <div class="timeline-end timeline-box">Project kickoff</div>
                <hr />
              </li>
              <li>
                <hr />
                <div class="timeline-middle"><span class="hero-check-circle size-4 text-primary" aria-hidden="true"></span></div>
                <div class="timeline-end timeline-box">Design complete</div>
                <hr />
              </li>
              <li>
                <hr />
                <div class="timeline-middle"><span class="hero-clock size-4 text-muted-foreground" aria-hidden="true"></span></div>
                <div class="timeline-end timeline-box">Launch</div>
              </li>
            </ul>
            """
          }
        ]
      },
      %{
        slug: "chat",
        title: "Chat",
        description: "Chat-bubble message rows aligned left or right.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="w-full">
              <div class="chat chat-start">
                <div class="chat-bubble">You underestimate my power!</div>
              </div>
              <div class="chat chat-end">
                <div class="chat-bubble chat-bubble-primary">Don't try it 😈</div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "rating",
        title: "Rating",
        description: "A star rating input.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="rating">
              <input type="radio" name="rating-demo" class="mask mask-star-2 bg-warning" aria-label="1" />
              <input type="radio" name="rating-demo" class="mask mask-star-2 bg-warning" aria-label="2" checked />
              <input type="radio" name="rating-demo" class="mask mask-star-2 bg-warning" aria-label="3" />
              <input type="radio" name="rating-demo" class="mask mask-star-2 bg-warning" aria-label="4" />
              <input type="radio" name="rating-demo" class="mask mask-star-2 bg-warning" aria-label="5" />
            </div>
            """
          }
        ]
      },
      %{
        slug: "radial-progress",
        title: "Radial Progress",
        description: "A circular percentage progress ring.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="flex items-center gap-6">
              <div class="radial-progress text-sm" style="--value:70;" role="progressbar" aria-valuenow="70" aria-valuemin="0" aria-valuemax="100" aria-label="70%">70%</div>
              <div class="radial-progress text-sm" style="--value:40;" role="progressbar" aria-valuenow="40" aria-valuemin="0" aria-valuemax="100" aria-label="40%">40%</div>
              <div class="radial-progress text-primary text-sm" style="--value:90;" role="progressbar" aria-valuenow="90" aria-valuemin="0" aria-valuemax="100" aria-label="90%">90%</div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "indicator",
        title: "Indicator",
        description: "A corner badge overlaid on another element.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="indicator">
              <span class="indicator-item badge badge-error">9</span>
              <button class="btn btn-outline">
                <span class="hero-bell size-4" aria-hidden="true"></span> Inbox
              </button>
            </div>
            """
          }
        ]
      },
      %{
        slug: "status",
        title: "Status",
        description: "A tiny status dot for online/offline state.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="flex items-center gap-6">
              <span class="inline-flex items-center gap-2 text-sm">
                <span class="status status-success"></span> Online
              </span>
              <span class="inline-flex items-center gap-2 text-sm">
                <span class="status status-error"></span> Offline
              </span>
            </div>
            """
          }
        ]
      },
      %{
        slug: "countdown",
        title: "Countdown",
        description: "An animated numeric odometer for countdowns.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <span class="countdown font-mono text-2xl">
              <span style="--value:42;" aria-live="polite">42</span>
            </span>
            """
          }
        ]
      },
      %{
        slug: "mockup",
        title: "Mockup",
        description: "Browser and code window mockup frames.",
        examples: [
          %{
            title: "Browser & code",
            center: false,
            code: ~S"""
            <div class="w-full space-y-6">
              <div class="mockup-browser border border-base-300">
                <div class="mockup-browser-toolbar">
                  <div class="input">https://shadcn-daisyui.dev</div>
                </div>
                <div class="flex justify-center px-4 py-6 text-sm text-muted-foreground">Hello, world!</div>
              </div>
              <div class="mockup-code">
                <pre data-prefix="$"><code>mix phx.server</code></pre>
                <pre data-prefix=">" class="text-success"><code>running on :4000</code></pre>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "link",
        title: "Link",
        description: "A styled inline anchor.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="flex flex-wrap gap-4 text-sm">
              <a class="link link-primary">Primary link</a>
              <a class="link">Default link</a>
              <a class="link link-hover">Hover link</a>
            </div>
            """
          }
        ]
      },
      %{
        slug: "list",
        title: "List",
        description: "Vertical rows of items with avatars and actions.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <ul class="list w-full max-w-md rounded-xl border border-base-300">
              <li class="list-row flex items-center gap-3 p-3">
                <div class="avatar avatar-placeholder">
                  <div class="rounded-full text-xs w-8"><span class="font-medium">AB</span></div>
                </div>
                <div class="flex-1">
                  <div class="font-medium">Alex Brown</div>
                  <div class="text-xs text-muted-foreground">alex@example.com</div>
                </div>
                <button class="btn btn-ghost btn-sm btn-square" aria-label="More options"><span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span></button>
              </li>
              <li class="list-row flex items-center gap-3 p-3">
                <div class="avatar avatar-placeholder">
                  <div class="rounded-full text-xs w-8"><span class="font-medium">CD</span></div>
                </div>
                <div class="flex-1">
                  <div class="font-medium">Casey Day</div>
                  <div class="text-xs text-muted-foreground">casey@example.com</div>
                </div>
                <button class="btn btn-ghost btn-sm btn-square" aria-label="More options"><span class="hero-ellipsis-horizontal size-4" aria-hidden="true"></span></button>
              </li>
            </ul>
            """
          }
        ]
      },
      %{
        slug: "swap",
        title: "Swap",
        description: "An animated swap between two icons or states.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <label class="swap swap-rotate btn btn-outline btn-square">
              <input type="checkbox" aria-label="Toggle theme" />
              <span class="hero-sun swap-on size-5" aria-hidden="true"></span>
              <span class="hero-moon swap-off size-5" aria-hidden="true"></span>
            </label>
            """
          }
        ]
      },
      %{
        slug: "stack",
        title: "Stack",
        description: "Overlapping, stacked elements.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="stack size-20">
              <div class="card bg-primary text-primary-foreground"><div class="card-body items-center justify-center p-0">A</div></div>
              <div class="card bg-secondary text-secondary-foreground"><div class="card-body items-center justify-center p-0">B</div></div>
              <div class="card border border-base-300 bg-card"><div class="card-body items-center justify-center p-0">C</div></div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "mask",
        title: "Mask",
        description: "Clip an element to a shape.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="flex items-center gap-4">
              <div class="mask mask-squircle size-14 bg-primary"></div>
              <div class="mask mask-hexagon size-14 bg-secondary"></div>
              <div class="mask mask-star-2 size-14 bg-warning"></div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "navbar",
        title: "Navbar",
        description: "A top application bar.",
        guidance: %{
          use_when: [
            "Primary navigation at medium width; brand + search + account at any width",
            "Marketing/docs sites where a dock would be overkill"
          ],
          avoid_when: [
            "The only navigation on compact app screens - primary destinations belong in the dock",
            "Stuffing primary destinations into a hamburger menu"
          ],
          sizing:
            "h-14 bar, sticky, border-b border-base-300 with backdrop blur; contents are text-sm.",
          responsive:
            "Links collapse below md - keep brand, search, and account visible; move links to the dock or a drawer of secondary items.",
          ios:
            "The navigation bar (large title) - it comes from NavigationStack, never hand-built."
        },
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="navbar w-full rounded-xl border border-base-300 bg-base-100">
              <div class="flex-1"><a class="btn btn-ghost text-base">Acme Inc</a></div>
              <div class="flex-none">
                <ul class="menu menu-horizontal gap-1">
                  <li><a>Docs</a></li>
                  <li><a>Pricing</a></li>
                  <li><a class="btn btn-primary btn-sm text-primary-content">Sign in</a></li>
                </ul>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "footer",
        title: "Footer",
        description: "A multi-column page footer layout.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <footer class="footer w-full rounded-xl border border-base-300 bg-base-100 p-6">
              <nav>
                <h6 class="footer-title">Product</h6>
                <a class="link link-hover">Features</a>
                <a class="link link-hover">Pricing</a>
              </nav>
              <nav>
                <h6 class="footer-title">Company</h6>
                <a class="link link-hover">About</a>
                <a class="link link-hover">Contact</a>
              </nav>
              <nav>
                <h6 class="footer-title">Legal</h6>
                <a class="link link-hover">Terms</a>
                <a class="link link-hover">Privacy</a>
              </nav>
            </footer>
            """
          }
        ]
      },
      %{
        slug: "hero",
        title: "Hero",
        description: "A full-width hero section layout.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="hero w-full rounded-xl border border-base-300 bg-muted py-12">
              <div class="hero-content text-center">
                <div class="max-w-md space-y-3">
                  <h1 class="text-2xl font-bold tracking-tight">Build faster</h1>
                  <p class="text-sm text-muted-foreground">shadcn looks, daisyUI ergonomics - one theme file.</p>
                  <button class="btn btn-primary">Get started</button>
                </div>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "dock",
        title: "Dock",
        description: "A bottom navigation bar for mobile.",
        examples: [
          %{
            title: "Default",
            center: false,
            code: ~S"""
            <div class="relative h-24 w-full overflow-hidden rounded-xl border border-base-300">
              <div class="dock dock-sm" style="position:absolute">
                <button class="dock-active">
                  <span class="hero-home size-5" aria-hidden="true"></span><span class="dock-label">Home</span>
                </button>
                <button>
                  <span class="hero-magnifying-glass size-5" aria-hidden="true"></span><span class="dock-label">Search</span>
                </button>
                <button>
                  <span class="hero-user size-5" aria-hidden="true"></span><span class="dock-label">Profile</span>
                </button>
              </div>
            </div>
            """
          }
        ]
      },
      %{
        slug: "filter",
        title: "Filter",
        description: "A radio-button filter group with a reset.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <form class="filter">
              <input class="btn btn-square btn-outline" type="reset" value="×" aria-label="Clear filters" />
              <input class="btn btn-outline" type="radio" name="frameworks" aria-label="Svelte" />
              <input class="btn btn-outline" type="radio" name="frameworks" aria-label="Vue" />
              <input class="btn btn-outline" type="radio" name="frameworks" aria-label="React" />
            </form>
            """
          }
        ]
      },
      %{
        slug: "validator",
        title: "Validator",
        description: "Form-validation visual states with a hint.",
        examples: [
          %{
            title: "Default",
            code: ~S"""
            <div class="w-full max-w-sm space-y-1.5">
              <input type="email" class="input validator w-full" required placeholder="you@example.com" />
              <p class="validator-hint">Enter a valid email address</p>
            </div>
            """
          }
        ]
      }
    ]
  end

  # Selects in a dialog: the open list hangs over the dialog's edge (the
  # top layer) instead of making the dialog scroll.
  @dialog_scopes [
    {"read", "Read jobs"},
    {"write", "Create and edit jobs"},
    {"invoices", "Read invoices"},
    {"customers", "Read customers"},
    {"webhooks", "Receive webhooks"}
  ]
  @dialog_boards [
    {"install", "Installs"},
    {"service", "Service"},
    {"sales", "Sales"},
    {"warranty", "Warranty"},
    {"inspections", "Inspections"},
    {"commercial", "Commercial"}
  ]

  defp select_in_dialog_example do
    %{
      title: "In a dialog",
      about: [
        "The open list floats above the page in the browser's top layer, so a dialog, a sheet or a scrolling card never cuts it off or scrolls to make room. It opens below the trigger, or above it when there's more room there, and follows the trigger as the dialog scrolls. Esc closes the list and leaves the dialog open."
      ],
      heex: ~S"""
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
      """,
      code: """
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
      #{dialog_select("token_scopes", "token[scopes]", "What it may do", "Choose permissions", @dialog_scopes)}
      #{dialog_select("token_boards", "token[boards]", "Which boards", "Choose boards", @dialog_boards)}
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
      """
    }
  end

  defp dialog_select(id, name, label, placeholder, options) do
    rows =
      Enum.map_join(options, "\n", fn {value, text} ->
        ~s(            <button type="button" tabindex="-1" role="option" aria-selected="false" class="combo-item" data-select-item data-value="#{value}"><span class="facet-check" aria-hidden="true"><span class="hero-check size-3.5"></span></span><span data-label class="truncate">#{text}</span></button>)
      end)

    """
        <div class="space-y-2">
          <label for="#{id}-trigger" class="text-sm font-medium">#{label}</label>
          <div id="#{id}" data-select data-multiple data-full-width data-placeholder="#{placeholder}" class="relative w-full">
            <input type="hidden" name="#{name}" value="" data-select-sentinel />
            <button type="button" id="#{id}-trigger" role="combobox" aria-haspopup="listbox" aria-expanded="false" class="btn btn-outline w-full justify-between font-normal" data-select-trigger>
              <span class="flex min-w-0 items-center gap-1 text-muted-foreground" data-select-label>#{placeholder}</span>
              <span class="hero-chevron-down size-4 shrink-0 opacity-50" aria-hidden="true"></span>
            </button>
            <div class="popover-panel absolute z-50 mt-1 hidden w-full p-1" popover="manual" data-select-panel>
              <div role="listbox" aria-multiselectable="true" class="max-h-72 overflow-auto" data-select-list>
    #{rows}
              </div>
              <div class="-mx-1 mt-1 hidden border-t border-border px-1 pt-1" data-select-clear>
                <button type="button" class="combo-item justify-center" data-select-clear-btn>Clear</button>
              </div>
            </div>
          </div>
        </div>
    """
  end
end
