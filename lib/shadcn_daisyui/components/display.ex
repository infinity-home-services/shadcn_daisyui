defmodule ShadcnDaisyui.Components.Display do
  @moduledoc """
  Display components: accordion, avatar, empty state, item, attachment, chip
  row, reveal, progress, skeleton, spinner, and the toaster.

  Imported by `use ShadcnDaisyui.Components`.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  @doc """
  An accordion. One section open at a time by default (radio-based); pass
  `multiple` for independent sections.

      <.accordion id="faq">
        <:section title="Is it accessible?" open>Yes. It adheres to the WAI-ARIA pattern.</:section>
        <:section title="Is it styled?">Yes, shadcn-matched out of the box.</:section>
      </.accordion>

  Opt in to a section card: `<:header>` puts content above the rows in the
  same card (padded like a card body), and `flush` runs the rows edge to edge,
  each keeping the card's 24px inset, with a 1px line under the header and
  between rows.

      <.accordion id="timeline" flush>
        <:header>
          <.card_title>Timeline</.card_title>
          <.card_description>Every step of this job so far.</.card_description>
        </:header>
        <:section title="Inquiry received" open>…</:section>
        <:section title="Estimate sent">…</:section>
      </.accordion>
  """
  attr(:id, :string, required: true)
  attr(:multiple, :boolean, default: false, doc: "allow several sections open at once")

  attr(:flush, :boolean,
    default: false,
    doc: "rows run edge to edge with the card's inset inside each row"
  )

  attr(:class, :any, default: nil)

  slot(:header, doc: "content above the rows in the same card (title, description, action)")

  slot :section, required: true do
    attr(:title, :string, required: true)
    attr(:open, :boolean)
  end

  # Without :header or flush the markup is exactly the pre-0.17 output (pinned by
  # a test); the opt-ins render through the second clause.
  def accordion(%{header: [], flush: false} = assigns) do
    ~H"""
    <div class={["card w-full", @class]}>
      <div class="card-body py-1">
        <div :for={section <- @section} class="collapse collapse-arrow">
          <input
            type={(@multiple && "checkbox") || "radio"}
            name={!@multiple && @id}
            checked={section[:open]}
          />
          <div class="collapse-title">{section.title}</div>
          <div class="collapse-content">{render_slot(section)}</div>
        </div>
      </div>
    </div>
    """
  end

  def accordion(assigns) do
    ~H"""
    <div class={["card w-full", @flush && "accordion-flush", @class]}>
      <div :if={@header != []} class={["card-body accordion-header", !@flush && "pb-2"]}>
        {render_slot(@header)}
      </div>
      <div class={(@flush && "accordion-rows") || "card-body pt-0 pb-1"}>
        <div :for={section <- @section} class="collapse collapse-arrow">
          <input
            type={(@multiple && "checkbox") || "radio"}
            name={!@multiple && @id}
            checked={section[:open]}
          />
          <div class="collapse-title">{section.title}</div>
          <div class="collapse-content">{render_slot(section)}</div>
        </div>
      </div>
    </div>
    """
  end

  @doc """
  An avatar with image or initials fallback.

      <.avatar src={@user.photo_url} alt={@user.name} fallback="JD" />
      <.avatar fallback="UI" shape="rounded-lg" />
      <.avatar fallback="KU" class="w-6" />

  Size it with a width in `class` (default `w-10`). The initials follow the
  width: 10px at `w-6`, `text-xs` at `w-8`, `text-sm` at `w-10` and
  `text-base` from `w-12` (`size-*` works too). A text size of your own in
  `class` (`class="w-6 text-xs"`) wins.
  """
  attr(:src, :string, default: nil)
  attr(:alt, :string, default: nil)
  attr(:fallback, :string, default: nil, doc: "initials shown when there is no image")
  attr(:shape, :string, default: "rounded-full")
  attr(:class, :any, default: "w-10", doc: "size classes: a width, and a text size if you like")

  def avatar(assigns) do
    assigns = assign(assigns, :text, initials_text(assigns.class))

    ~H"""
    <div class={["avatar", !@src && "avatar-placeholder"]}>
      <div class={[@shape, @text, @class]}>
        <img :if={@src} src={@src} alt={@alt} />
        <span :if={!@src} class="font-medium">{@fallback}</span>
      </div>
    </div>
    """
  end

  # The initials' size for an avatar's classes: none when they hold a text
  # size of their own (it wins), else one that fits the width (`w-N` /
  # `size-N`), `text-sm` for a width we can't read. Unprefixed classes only:
  # `sm:w-12` leaves the phone size alone.
  defp initials_text(class) do
    tokens =
      class
      |> List.wrap()
      |> List.flatten()
      |> Enum.filter(&is_binary/1)
      |> Enum.flat_map(&String.split/1)

    if Enum.any?(
         tokens,
         &Regex.match?(~r/^text-(xs|sm|base|lg|[2-9]?xl|\[[\d.]+(rem|px|em)\])$/, &1)
       ) do
      nil
    else
      width =
        Enum.find_value(tokens, fn t ->
          with [_, n] <- Regex.run(~r/^(?:w|size)-(\d+(?:\.\d+)?)$/, t),
               {w, ""} <- Float.parse(n),
               do: w,
               else: (_ -> nil)
        end)

      cond do
        is_nil(width) -> "text-sm"
        width <= 6 -> "text-[0.625rem]"
        width <= 8 -> "text-xs"
        width <= 11 -> "text-sm"
        true -> "text-base"
      end
    end
  end

  @doc """
  A stacked group of avatars.

      <.avatar_group>
        <.avatar fallback="AB" class="w-10" />
        <.avatar fallback="CD" class="w-10" />
        <.avatar fallback="+3" class="w-10" />
      </.avatar_group>
  """
  attr(:class, :any, default: nil)
  slot(:inner_block, required: true)

  def avatar_group(assigns) do
    ~H"""
    <div class={["avatar-group -space-x-3", @class]}>{render_slot(@inner_block)}</div>
    """
  end

  @doc """
  A progress bar.

      <.progress value={60} />
  """
  attr(:value, :integer, default: nil, doc: "omit for an indeterminate bar")
  attr(:max, :integer, default: 100)
  attr(:class, :any, default: "w-full")

  def progress(assigns) do
    ~H"""
    <progress class={["progress", @class]} value={@value} max={@max}></progress>
    """
  end

  @doc """
  A skeleton placeholder. Size it with classes.

      <.skeleton class="h-4 w-48" />
      <.skeleton class="h-10 w-10 rounded-full" />
  """
  attr(:class, :any, default: "h-4 w-full")

  def skeleton(assigns) do
    ~H"""
    <div class={["skeleton", @class]}></div>
    """
  end

  @doc """
  A loading spinner.

      <.spinner />
      <.spinner size="loading-sm" />
  """
  attr(:size, :string, default: nil, values: [nil, "loading-xs", "loading-sm", "loading-lg"])
  attr(:class, :any, default: nil)

  def spinner(assigns) do
    ~H"""
    <span class={["loading loading-spinner", @size, @class]}></span>
    """
  end

  @doc """
  The toaster: where `toast()` (from the bundled JS) and `push_toast/3` render
  Sonner toasts - a port of svelte-sonner, set up as shadcn-svelte ships it
  (popover colours, lucide icons). Put one in your root layout. It needs the
  `ShadcnToaster` hook for server-pushed toasts (`push_toast/3`); client-only
  `toast()` calls work without it.

  The section only carries the options. Toasts render in the browser's top
  layer and move into an open modal (sheet, dialog, drawer, command palette),
  so they show above it and stay clickable.

      <.toaster />
      <.toaster position="top-center" rich_colors close_button />
      <.toaster offset={%{bottom: 80}} toast_options={%{classes: %{title: "tracking-tight"}}} />

  Custom icons go in slots (`<:success_icon>`, `<:info_icon>`,
  `<:warning_icon>`, `<:error_icon>`, `<:loading_icon>`, `<:close_icon>`); an
  empty slot hides that icon. Give a loading icon `data-sonner-spin` to spin it.

      <.toaster>
        <:success_icon><.icon name="hero-check-circle" class="size-4" /></:success_icon>
      </.toaster>

  A second toaster takes a `toaster_id`; toasts reach it with
  `toast("…", { toasterId: "inbox" })` or `push_toast(socket, "…", toaster_id: "inbox")`.

  For form/validation feedback tied to a page, prefer `<.flash>` or inline
  errors; toasts are for brief confirmations that disappear.
  """
  attr(:id, :string, default: "toaster")

  attr(:toaster_id, :string,
    default: nil,
    doc: "names this toaster; toasts with a matching `toasterId` render here"
  )

  attr(:position, :string,
    default: "bottom-right",
    values: ~w(top-left top-center top-right bottom-left bottom-center bottom-right)
  )

  attr(:theme, :string,
    default: "auto",
    values: ~w(auto light dark system),
    doc: "sonner's light/dark palette: `auto` follows the page's theme, `system` the OS"
  )

  attr(:expand, :boolean, default: false, doc: "show every toast expanded instead of stacked")

  attr(:rich_colors, :boolean,
    default: false,
    doc: "sonner's tinted success/info/warning/error toasts"
  )

  attr(:close_button, :boolean, default: false, doc: "show a close button on every toast")
  attr(:invert, :boolean, default: false, doc: "dark toasts on a light page, light on a dark one")
  attr(:duration, :any, default: 4000, doc: "default auto-dismiss time in ms, or `:infinity`")
  attr(:visible_toasts, :integer, default: 3)
  attr(:gap, :integer, default: 14, doc: "px between expanded toasts")

  attr(:offset, :any,
    default: nil,
    doc:
      "distance from the viewport edge: px integer, a CSS length, or `%{top:, right:, bottom:, left:}` (24px)"
  )

  attr(:mobile_offset, :any, default: nil, doc: "the same, up to 600px wide (16px)")

  attr(:hotkey, :list,
    default: ~w(altKey KeyT),
    doc: "keys that focus the toasts (KeyboardEvent props / codes); `[]` turns it off"
  )

  attr(:dir, :string, default: "auto", values: ~w(auto ltr rtl))

  attr(:swipe_directions, :list,
    default: nil,
    doc: "edges a swipe dismisses toward (`top right bottom left`); default: the position's"
  )

  attr(:pause_when_page_is_hidden, :boolean, default: true)

  attr(:toast_options, :map,
    default: %{},
    doc:
      "defaults for every toast: `class`, `description_class`, `style`, `unstyled`, `duration`, `close_button`, `action_button_style`, `cancel_button_style`, `close_button_aria_label`, `classes` (`toast title description content icon loader action_button cancel_button close_button` and per type)"
  )

  attr(:container_aria_label, :string, default: "Notifications")
  attr(:close_button_aria_label, :string, default: "Close toast")
  attr(:class, :any, default: nil, doc: "classes for each toast list (sonner's Toaster `class`)")

  slot(:success_icon)
  slot(:info_icon)
  slot(:warning_icon)
  slot(:error_icon)
  slot(:loading_icon)
  slot(:close_icon)

  def toaster(assigns) do
    assigns =
      assigns
      |> assign(:icons, toaster_icons(assigns))
      |> assign(:toaster_class, class_string(assigns[:class]))

    ~H"""
    <section
      id={@id}
      phx-hook="ShadcnToaster"
      phx-update="ignore"
      data-sonner-section
      data-toaster-id={@toaster_id}
      data-position={@position}
      data-toast-theme={@theme}
      data-expand={to_string(@expand)}
      data-rich-colors={to_string(@rich_colors)}
      data-close-button={to_string(@close_button)}
      data-invert={to_string(@invert)}
      data-duration={@duration}
      data-visible-toasts={@visible_toasts}
      data-gap={@gap}
      data-offset={toaster_offset(@offset)}
      data-mobile-offset={toaster_offset(@mobile_offset)}
      data-hotkey={Enum.join(@hotkey, ",")}
      data-dir={@dir}
      data-swipe-directions={@swipe_directions && Enum.join(@swipe_directions, ",")}
      data-pause-when-page-is-hidden={to_string(@pause_when_page_is_hidden)}
      data-toast-options={@toast_options != %{} && json(camelize_keys(@toast_options))}
      data-container-aria-label={@container_aria_label}
      data-close-button-aria-label={@close_button_aria_label}
      data-toaster-class={@toaster_class}
      hidden
    >
      <template :for={{type, slot} <- @icons} data-sonner-icon={type}>{render_slot(slot)}</template>
    </section>
    """
  end

  defp toaster_icons(assigns) do
    for type <- ~w(success info warning error loading close)a,
        slot = assigns[:"#{type}_icon"] || [],
        slot != [],
        do: {type, slot}
  end

  defp toaster_offset(nil), do: nil
  defp toaster_offset(px) when is_integer(px), do: "#{px}px"
  defp toaster_offset(length) when is_binary(length), do: length

  defp toaster_offset(%{} = sides) do
    sides
    |> Map.new(fn {side, v} -> {side, toaster_offset(v)} end)
    |> json()
  end

  defp class_string(nil), do: nil

  defp class_string(list) when is_list(list),
    do: list |> List.flatten() |> Enum.filter(& &1) |> Enum.join(" ")

  defp class_string(class), do: class

  # sonner's option names: description_class -> descriptionClass
  defp camelize_keys(%{} = map) do
    Map.new(map, fn {k, v} -> {camelize(k), camelize_keys(v)} end)
  end

  defp camelize_keys(v), do: v

  defp camelize(key) do
    [first | rest] = key |> to_string() |> String.split("_")
    Enum.join([first | Enum.map(rest, &String.capitalize/1)])
  end

  # A small JSON encoder for the options above (the package has no JSON dependency).
  defp json(%{} = map) do
    "{" <> Enum.map_join(map, ",", fn {k, v} -> json(to_string(k)) <> ":" <> json(v) end) <> "}"
  end

  defp json(list) when is_list(list), do: "[" <> Enum.map_join(list, ",", &json/1) <> "]"
  defp json(v) when is_boolean(v) or is_number(v), do: to_string(v)
  defp json(nil), do: "null"
  defp json(:infinity), do: json("infinity")
  defp json(v) when is_atom(v), do: json(Atom.to_string(v))

  defp json(s) when is_binary(s) do
    escaped =
      for <<c::utf8 <- s>>, into: "" do
        case c do
          ?" -> "\\\""
          ?\\ -> "\\\\"
          ?\n -> "\\n"
          ?\r -> "\\r"
          ?\t -> "\\t"
          c when c < 0x20 -> "\\u" <> String.pad_leading(Integer.to_string(c, 16), 4, "0")
          c -> <<c::utf8>>
        end
      end

    "\"" <> escaped <> "\""
  end

  @doc """
  Deprecated: use `toaster/1`. Kept so existing root layouts keep working;
  renders a toaster with the old `toast-host` id.
  """
  attr(:id, :string, default: "toast-host")
  attr(:class, :any, default: nil)

  def toast_host(assigns), do: toaster(assigns)

  @doc """
  Sends a toast to the page's `<.toaster>` from a LiveView.

      {:noreply, push_toast(socket, "Event has been created",
        description: "Sunday, December 03 at 9:00 AM",
        action: %{label: "Undo", event: "undo", value: %{id: event.id}})}

      push_toast(socket, "Saved", type: :success)

  Options: `:type` (`:default | :success | :info | :warning | :error | :loading`),
  `:description`, `:duration` (ms or `:infinity`), `:position`, `:id` (reuse to
  update a toast: a loading toast, then its result), `:important` (assertive
  announcement), `:close_button`, `:rich_colors`, `:invert`, `:dismissible`
  (`false`: no swipe or close), `:icon` (a heroicon class, `"hero-sparkles"`, or
  `false` for none), `:class`, `:description_class`, `:classes` (as the
  toaster's `toast_options`), `:unstyled`, `:toaster_id`, `:test_id`, `:action` /
  `:cancel` (`%{label: ..., event: ..., value: %{...}}` - clicking pushes `event`
  back to the LiveView, or `%{label: "Reload", reload: true}` - clicking loads
  the current page again in full, in the browser, with no round trip, so it
  works while the socket is down; a button takes `event` or `reload`, not
  both). `push_toast(socket, nil, dismiss: id)` dismisses one (or all, with
  `dismiss: true`).

      push_toast(socket, "A new version is available",
        id: "new-version",
        duration: :infinity,
        close_button: true,
        action: %{label: "Reload", reload: true})

  (`ShadcnDaisyui.NewVersion` sends that toast after a deploy.)
  """
  @push_toast_keys [
    :id,
    :description,
    :position,
    :important,
    :close_button,
    :rich_colors,
    :invert,
    :dismissible,
    :icon,
    :class,
    :description_class,
    :unstyled,
    :toaster_id,
    :test_id
  ]

  def push_toast(socket, message, opts \\ []) do
    payload =
      case Keyword.get(opts, :dismiss) do
        nil ->
          opts
          |> Keyword.take(@push_toast_keys)
          |> Map.new()
          |> Map.put(:message, message)
          |> Map.put(:type, opts |> Keyword.get(:type, :default) |> to_string())
          |> put_duration(opts[:duration])
          |> put_classes(opts[:classes])
          |> put_button(:action, opts[:action])
          |> put_button(:cancel, opts[:cancel])

        true ->
          %{dismiss: true}

        id ->
          %{dismiss: true, id: id}
      end

    Phoenix.LiveView.push_event(socket, "shadcn:toast", payload)
  end

  defp put_duration(payload, nil), do: payload
  defp put_duration(payload, :infinity), do: Map.put(payload, :duration, "infinity")
  defp put_duration(payload, ms), do: Map.put(payload, :duration, ms)

  defp put_classes(payload, nil), do: payload
  defp put_classes(payload, classes), do: Map.put(payload, :classes, camelize_keys(classes))

  defp put_button(payload, _key, nil), do: payload

  defp put_button(payload, key, button) when is_map(button) do
    if button[:reload] && button[:event] do
      raise ArgumentError,
            "push_toast/3: the #{key} button takes :event or :reload, not both; got: " <>
              inspect(button)
    end

    button =
      button
      |> Map.take([:label, :event, :value, :reload])
      |> Map.reject(fn {k, v} -> k == :reload and v != true end)

    Map.put(payload, key, button)
  end

  # ----------------------------------------------------------------------------
  # Empty
  # ----------------------------------------------------------------------------
  @doc ~S"""
  An empty state (shadcn's Empty): "nothing here yet" pages, empty lists and
  empty tables. An icon in a 40px muted circle, a short title, one muted
  line saying what belongs there, and an optional action.

      <.empty icon="hero-document-text" title="No invoices yet">
        Invoices you send show up here.
        <:actions><.button size="sm" navigate={~p"/invoices/new"}>New invoice</.button></:actions>
      </.empty>

  On its own it is a bordered card (`variant="card"`, the default). Inside a
  table or card use `variant="plain"`: a centred block without its own
  border (`<.data_table>`'s `:empty` uses it, below the header, not as a
  row). `<:media>` replaces the icon with your own content in the circle (an
  avatar, an SVG).
  """
  attr(:icon, :string, default: nil, doc: "a heroicon class in the circle, e.g. \"hero-inbox\"")
  attr(:title, :string, default: nil)
  attr(:variant, :string, default: "card", values: ~w(card plain))
  attr(:class, :any, default: nil)
  attr(:rest, :global)
  slot(:media, doc: "the circle's content, instead of `icon`")
  slot(:inner_block, doc: "one muted line: what belongs here")
  slot(:actions, doc: "an action under the text (`size=\"sm\"` buttons)")

  def empty(assigns) do
    ~H"""
    <div class={["empty-state", @class]} data-variant={@variant} {@rest}>
      <div :if={@media != [] or @icon} class="empty-state-media" aria-hidden="true">
        <%= if @media != [] do %>
          {render_slot(@media)}
        <% else %>
          <span class={[@icon, "size-5"]}></span>
        <% end %>
      </div>
      <p :if={@title} class="empty-state-title">{@title}</p>
      <div :if={@inner_block != []} class="empty-state-description">{render_slot(@inner_block)}</div>
      <div :if={@actions != []} class="empty-state-actions">{render_slot(@actions)}</div>
    </div>
    """
  end

  # ----------------------------------------------------------------------------
  # Item
  # ----------------------------------------------------------------------------
  @doc """
  A flexible row: media, title, description, and actions. Use it for settings
  rows, file/member lists, and notification rows. Pass `href`, `navigate`, or
  `patch` to make the whole row a link.

      <.item variant="outline">
        <:media variant="icon"><.icon name="hero-shield-check" /></:media>
        <:title>Two-factor authentication</:title>
        <:description>Verify via email or phone number.</:description>
        <:actions><.button size="sm">Enable</.button></:actions>
      </.item>

  Variants: `default` (borderless), `outline`, `muted`. Sizes: `default`, `sm`,
  `xs`. Media variants: `default`, `icon` (16px glyph), `image` (40px thumb).
  `<:header>` / `<:footer>` span the full row above / below. Extra content in the
  inner block renders under the description.
  """
  attr(:variant, :string, default: "default", values: ~w(default outline muted))
  attr(:size, :string, default: "default", values: ~w(default sm xs))
  attr(:href, :any, default: nil)
  attr(:navigate, :any, default: nil)
  attr(:patch, :any, default: nil)
  attr(:class, :any, default: nil)
  attr(:rest, :global, include: ~w(role method download target rel))

  slot :media do
    attr(:variant, :string, values: ~w(default icon image))
    attr(:class, :any)
  end

  slot(:title)
  slot(:description)
  slot(:actions)
  slot(:header)
  slot(:footer)
  slot(:inner_block)

  def item(assigns) do
    assigns =
      assign(assigns, :link?, !!(assigns.href || assigns.navigate || assigns.patch))

    ~H"""
    <.link
      :if={@link?}
      href={@href}
      navigate={@navigate}
      patch={@patch}
      data-slot="item"
      data-variant={@variant}
      data-size={@size}
      class={@class}
      {@rest}
    >
      <.item_parts
        header={@header}
        media={@media}
        title={@title}
        description={@description}
        inner_block={@inner_block}
        actions={@actions}
        footer={@footer}
      />
    </.link>
    <div :if={!@link?} data-slot="item" data-variant={@variant} data-size={@size} class={@class} {@rest}>
      <.item_parts
        header={@header}
        media={@media}
        title={@title}
        description={@description}
        inner_block={@inner_block}
        actions={@actions}
        footer={@footer}
      />
    </div>
    """
  end

  defp item_parts(assigns) do
    ~H"""
    <div :if={@header != []} data-slot="item-header">{render_slot(@header)}</div>
    <div
      :for={media <- @media}
      data-slot="item-media"
      data-variant={media[:variant] || "default"}
      class={media[:class]}
    >
      {render_slot(media)}
    </div>
    <div
      :if={@title != [] or @description != [] or @inner_block != []}
      data-slot="item-content"
    >
      <div :if={@title != []} data-slot="item-title">{render_slot(@title)}</div>
      <p :if={@description != []} data-slot="item-description">{render_slot(@description)}</p>
      {render_slot(@inner_block)}
    </div>
    <div :if={@actions != []} data-slot="item-actions">{render_slot(@actions)}</div>
    <div :if={@footer != []} data-slot="item-footer">{render_slot(@footer)}</div>
    """
  end

  @doc """
  A vertical list of items (`role="list"`). Give each `<.item>` `role="listitem"`,
  and separate them with `<.item_separator />` if you want rules between rows.

      <.item_group>
        <.item :for={u <- @users} role="listitem" size="sm">
          <:media><.avatar fallback={u.initials} class="w-8" /></:media>
          <:title>{u.name}</:title>
          <:description>{u.email}</:description>
        </.item>
      </.item_group>
  """
  attr(:class, :any, default: nil)
  attr(:rest, :global)
  slot(:inner_block, required: true)

  def item_group(assigns) do
    ~H"""
    <div role="list" data-slot="item-group" class={@class} {@rest}>{render_slot(@inner_block)}</div>
    """
  end

  @doc "A 1px horizontal rule between items in an `item_group/1`."
  attr(:class, :any, default: nil)

  def item_separator(assigns) do
    ~H"""
    <div role="separator" aria-orientation="horizontal" data-slot="item-separator" class={@class}></div>
    """
  end

  # ----------------------------------------------------------------------------
  # Attachment
  # ----------------------------------------------------------------------------
  @doc """
  A file or image attachment: media, name, metadata, upload state, and actions.

      <.attachment state="uploading">
        <:media><.spinner size="loading-sm" /></:media>
        <:title>design-system.zip</:title>
        <:description>Uploading · 64%</:description>
        <:actions>
          <.attachment_action label="Cancel upload" phx-click="cancel" phx-value-ref={@ref}>
            <.icon name="hero-x-mark" />
          </.attachment_action>
        </:actions>
      </.attachment>

  `state`: `idle` (dashed border, ready to upload), `uploading` / `processing`
  (title shimmers, image dimmed), `error` (destructive tint), `done`. Sizes:
  `default`, `sm`, `xs`. `orientation="vertical"` makes an image-first tile.
  Media `variant="image"` holds an `<img>`; the default `icon` variant holds a
  glyph or spinner. Add `<:trigger label="Preview …" phx-click={...}>` to make the
  whole tile clickable while the actions stay independently clickable above it.
  """
  attr(:state, :string, default: "done", values: ~w(idle uploading processing error done))
  attr(:size, :string, default: "default", values: ~w(default sm xs))
  attr(:orientation, :string, default: "horizontal", values: ~w(horizontal vertical))
  attr(:class, :any, default: nil)
  attr(:rest, :global)

  slot :media do
    attr(:variant, :string, values: ~w(icon image))
    attr(:class, :any)
  end

  slot(:title)
  slot(:description)
  slot(:actions)

  slot :trigger, doc: "a full-tile button (label it); put phx-click / JS on it" do
    attr(:label, :string, required: true)
    attr(:"phx-click", :any)
    attr(:"phx-value-id", :any)
    attr(:"phx-target", :any)
  end

  slot(:inner_block)

  def attachment(assigns) do
    ~H"""
    <div
      data-slot="attachment"
      data-state={@state}
      data-size={@size}
      data-orientation={@orientation}
      class={@class}
      {@rest}
    >
      <div
        :for={media <- @media}
        data-slot="attachment-media"
        data-variant={media[:variant] || "icon"}
        class={media[:class]}
      >
        {render_slot(media)}
      </div>
      <div :if={@title != [] or @description != []} data-slot="attachment-content">
        <span :if={@title != []} data-slot="attachment-title">{render_slot(@title)}</span>
        <span :if={@description != []} data-slot="attachment-description">
          {render_slot(@description)}
        </span>
      </div>
      {render_slot(@inner_block)}
      <div :if={@actions != []} data-slot="attachment-actions">{render_slot(@actions)}</div>
      <button
        :for={trigger <- @trigger}
        type="button"
        data-slot="attachment-trigger"
        aria-label={trigger.label}
        {Phoenix.Component.assigns_to_attributes(trigger, [:label])}
      >
      </button>
    </div>
    """
  end

  @doc """
  An icon button for an attachment's `<:actions>` (ghost, 24px). `label` is
  required - it becomes the accessible name and tooltip.

      <.attachment_action label="Remove report.pdf" phx-click="remove">
        <.icon name="hero-x-mark" />
      </.attachment_action>
  """
  attr(:label, :string, required: true)
  attr(:variant, :string, default: "ghost", values: ~w(ghost secondary outline))
  attr(:class, :any, default: nil)
  attr(:rest, :global, include: ~w(type disabled form name value href download))
  slot(:inner_block, required: true)

  def attachment_action(assigns) do
    assigns =
      assign(
        assigns,
        :vclass,
        %{
          "ghost" => "btn-ghost",
          "secondary" => "btn-secondary",
          "outline" => "btn-outline"
        }[assigns.variant]
      )

    ~H"""
    <button
      type="button"
      data-slot="attachment-action"
      class={["btn btn-square btn-xs", @vclass, @class]}
      aria-label={@label}
      title={@label}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  @doc """
  A horizontally scrolling, snap-aligned row of attachments.

      <.attachment_group>
        <.attachment :for={f <- @files} class="w-64">…</.attachment>
      </.attachment_group>
  """
  attr(:class, :any, default: nil)
  attr(:rest, :global)
  slot(:inner_block, required: true)

  def attachment_group(assigns) do
    ~H"""
    <div data-slot="attachment-group" class={@class} {@rest}>{render_slot(@inner_block)}</div>
    """
  end

  # ----------------------------------------------------------------------------
  # Chip row
  # ----------------------------------------------------------------------------
  @chip_variants %{"secondary" => "badge-secondary", "outline" => "badge-outline"}

  @doc """
  One line of removable chips (active filters, recipients, tags) that fits its
  width. Needs the `ShadcnChipRow` hook.

  Chips that don't fit collapse into a trailing "+N" chip that opens a popover
  listing them, each still removable. The popover opens in the browser's top
  layer, so nothing clips it (a `<.data_table>` cell, a scrolling card); it
  follows "+N" while anything scrolls and closes once "+N" scrolls out of
  view. `:action` content (e.g. "Clear all") always stays visible at the end
  of the row. The row re-fits on resize and after LiveView patches.

      <.chip_row id="active-filters" aria-label="Active filters">
        <:chip :for={f <- @filters} value={f.id} on_remove={JS.push("remove_filter", value: %{id: f.id})}>
          {f.label}
        </:chip>
        <:action>
          <button type="button" class="btn btn-ghost btn-sm" phx-click="clear_filters">Clear all</button>
        </:action>
      </.chip_row>

  Each remove button is named "Remove" plus the chip's text (override with
  `remove_label`). Without `on_remove` (dead views, plain HTML) the hook
  dispatches a cancelable `chip-remove` event (`detail: { value }`) from the
  root and, unless it is prevented, removes the chip itself. Likewise a button
  marked `data-chip-row-clear` (e.g. in `:action`) dispatches `chip-clear` and
  removes every chip; with `phx-click` it is left to the server.

  Chips animate (transform and opacity, instant under reduced motion): one
  added after mount scales and fades in while the chips after it slide over;
  a removed one leaves the flow, scales and fades out where it stood while its
  neighbours slide into its place, and "+N" recounts once it is gone. Give
  every chip a `value` - its DOM id follows the value, so a patch removes
  that chip (without one, chips are keyed by position). A chip removed and
  rendered again before its exit ends (the same value back, e.g. a filter
  changed in two quick patches) cancels the exit and stays.

  Put the row inside `reveal/1` to slide it in and out as chips come and go.
  Keep the row rendered (no `:if`) and let `open` drive the reveal: each chip
  and the actions carry a `phx-remove` that keeps them for the 180ms
  collapse, so removing the last chip closes the reveal around it.

      <.reveal open={@filters != []}>
        <.chip_row id="active-filters">…</.chip_row>
      </.reveal>

  ## Stacked chips

  A filter with several values is one chip: give it `items`. With two or more
  it renders as a stack, the first value's name and a count ("Acme sandbox
  +2") with card edges behind it, and the inner block is the filter's name for
  screen readers. With one item it is a normal chip showing that item.

      <:chip
        value="brands"
        items={for b <- @brands, do: %{value: b.id, label: b.name, on_remove: JS.push("remove_brand", value: %{id: b.id})}}
        on_remove="clear_brands"
      >
        Brands
      </:chip>

  Its values open inline in the row, sliding out of the stack, each with its own
  ×, and the chips after it slide over to make room: on hover (under
  `@media (hover: hover)`, after a short pause, closing about 150ms after the
  pointer leaves the stack and values), on keyboard focus (closing when focus
  leaves them, or on Esc, which puts focus on the stack) and on a tap (a tap
  outside closes it). One stack is open at a time. The row stays on one line:
  chips after the stack fold into "+N" when there is no room, then the last
  values do, and "+N" opens by itself when no value fits (a phone). The stack's face and × never move. The stack's `on_remove` clears
  the whole filter; `removable={false}` hides only that ×, and an item's
  `removable: false` hides its own. A closed stack counts as one chip when the
  row fits, and in the "+N" popover its values show flat.

  After a value is removed focus moves to the next ×, or, once one value is
  left, to that chip's ×. Without `on_remove` the hook removes the value itself
  after a cancelable `chip-remove` event (`detail: { value, item, index }`).
  Give every item a `value`: the DOM id follows it.
  """
  attr(:id, :string, required: true)
  attr(:aria_label, :string, default: "Chips", doc: "names the group of chips")
  attr(:variant, :string, default: "secondary", values: ~w(secondary outline))

  attr(:more_label, :string,
    default: "Show {count} more",
    doc: "accessible name of the +N chip; {count} is replaced"
  )

  attr(:class, :any, default: nil)
  attr(:rest, :global)

  slot :chip, required: true do
    attr(:value, :any, doc: "identifies the chip in the chip-remove event")

    attr(:on_remove, :any,
      doc:
        "what the remove button runs: an event name or a JS command (run from the chip's label, so a push carries only its own value)"
    )

    attr(:remove_label, :string, doc: "accessible name of the remove button")
    attr(:removable, :boolean, doc: "false hides the remove button")

    attr(:tone, :string,
      doc:
        "phones, in a `<.table_toolbar>`: \"own\" (outlined) or \"added\" (filled in the primary colour)"
    )

    attr(:items, :list,
      doc:
        "[%{value, label, on_remove}] (optional removable, remove_label): two or more make a stack, and the inner block names the filter"
    )
  end

  slot(:action, doc: "trailing content that always stays visible, e.g. a Clear all button")

  def chip_row(assigns) do
    assigns =
      assigns
      |> assign(:chips, assigns.chip |> Enum.map(&unique_items/1) |> Enum.with_index())
      |> assign(:vclass, @chip_variants[assigns.variant])

    ~H"""
    <div
      id={@id}
      phx-hook="ShadcnChipRow"
      phx-mounted={keep_client_attrs(["data-ready"])}
      data-chip-row
      role="group"
      aria-label={@aria_label}
      class={["chip-row", @class]}
      {@rest}
    >
      <ul class="chip-row-chips" data-chip-row-chips>
        <.row_chip
          :for={{chip, i} <- @chips}
          chip={chip}
          id={"#{@id}-chip-#{chip_key(chip, i)}"}
          index={i}
          vclass={@vclass}
        />
      </ul>
      <div class="chip-row-more" data-chip-row-more hidden phx-mounted={keep_client_attrs(["hidden"])}>
        <button
          type="button"
          class="badge badge-outline chip chip-more"
          aria-expanded="false"
          aria-controls={"#{@id}-overflow"}
          data-chip-row-trigger
          data-more-label={@more_label}
          phx-mounted={keep_client_attrs(["aria-expanded", "aria-label", "data-count"])}
        >
        </button>
        <div
          id={"#{@id}-overflow"}
          class="popover-panel chip-row-panel"
          data-chip-row-panel
          popover="manual"
          tabindex="-1"
          hidden
          phx-mounted={keep_client_attrs(["hidden", "style"])}
        >
          <ul class="flex flex-wrap gap-2" aria-label={@aria_label}>
            <.chip_copies
              :for={{chip, i} <- @chips}
              chip={chip}
              id={"#{@id}-copy-#{chip_key(chip, i)}"}
              index={i}
              vclass={@vclass}
            />
          </ul>
        </div>
      </div>
      <div
        :if={@action != []}
        id={"#{@id}-actions"}
        class="chip-row-actions"
        data-chip-row-actions
        phx-remove={chip_exit()}
      >
        {render_slot(@action)}
      </div>
    </div>
    """
  end

  defp row_chip(%{chip: %{items: [_, _ | _]}} = assigns), do: chip_stack(assigns)

  defp row_chip(assigns) do
    ~H"""
    <.chip chip={@chip} id={@id} index={@index} vclass={@vclass} data-chip />
    """
  end

  # The +N popover's copy of a chip: a stack's values show flat, each its own
  # copy with the chip's index, so fitting shows or hides them together.
  defp chip_copies(%{chip: %{items: [_, _ | _]}} = assigns) do
    ~H"""
    <.chip_value
      :for={{item, j} <- Enum.with_index(@chip.items)}
      chip={@chip}
      item={item}
      id={"#{@id}-#{chip_key(item, j)}"}
      index={@index}
      vclass={@vclass}
      hidden
      data-chip-copy
    />
    """
  end

  defp chip_copies(assigns) do
    ~H"""
    <.chip chip={@chip} id={@id} index={@index} vclass={@vclass} hidden data-chip-copy />
    """
  end

  attr(:chip, :map, required: true)
  attr(:id, :string, required: true)
  attr(:index, :integer, required: true)
  attr(:vclass, :string, required: true)
  attr(:hidden, :boolean, default: false)
  attr(:rest, :global, include: ~w(data-chip data-chip-copy))

  # One item is a normal chip showing that item.
  defp chip(assigns) do
    assigns = assign(assigns, :only, List.first(assigns.chip[:items] || []))

    ~H"""
    <li
      id={@id}
      class={["badge chip", @vclass]}
      data-tone={@chip[:tone]}
      data-index={@index}
      data-value={@chip[:value]}
      hidden={@hidden}
      phx-mounted={keep_client_attrs(["hidden"])}
      phx-remove={chip_exit()}
      {@rest}
    >
      <span
        id={"#{@id}-label"}
        class="chip-label"
        data-chip-on-remove={remove_command(@chip[:on_remove] || (@only && @only[:on_remove]))}
      >{if @only, do: @only.label, else: render_slot(@chip)}</span>
      <button
        :if={@chip[:removable] != false && (@only || %{})[:removable] != false}
        type="button"
        id={"#{@id}-remove"}
        class="chip-remove"
        aria-label={@chip[:remove_label] || "Remove"}
        aria-labelledby={!@chip[:remove_label] && "#{@id}-remove #{@id}-label"}
        phx-click={remove_click(@chip[:on_remove] || (@only && @only[:on_remove]), "#{@id}-label")}
        data-chip-remove
      >
        <span class="hero-x-mark size-3" aria-hidden="true"></span>
      </button>
    </li>
    """
  end

  attr(:chip, :map, required: true)
  attr(:id, :string, required: true)
  attr(:index, :integer, required: true)
  attr(:vclass, :string, required: true)

  # The opener and the × are separate tab stops; the values follow them in the
  # row, so Tab reaches those next.
  defp chip_stack(assigns) do
    assigns = assign(assigns, :count, length(assigns.chip.items))

    ~H"""
    <li
      id={@id}
      class="chip-stack"
      data-index={@index}
      data-value={@chip[:value]}
      data-edges={min(@count - 1, 2)}
      phx-mounted={keep_client_attrs(["hidden"])}
      phx-remove={chip_exit()}
      data-chip
      data-chip-stack
    >
      <div class={["badge chip chip-stack-front", @vclass]} data-tone={@chip[:tone]} data-chip-stack-front>
        <button
          type="button"
          id={"#{@id}-open"}
          class="chip-stack-open"
          aria-expanded="false"
          aria-controls={"#{@id}-values"}
          phx-mounted={keep_client_attrs(["aria-expanded"])}
          data-chip-stack-open
        >
          <span class="chip-label chip-stack-name" aria-hidden="true" data-chip-stack-name>{hd(@chip.items).label}</span>
          <span class="chip-stack-count" aria-hidden="true" data-chip-stack-count>+{@count - 1}</span>
          <span class="sr-only"><span id={"#{@id}-name"} data-chip-on-remove={remove_command(@chip[:on_remove])}>{slot_text(render_slot(@chip))}</span>: <span data-chip-stack-values>{Enum.map_join(@chip.items, ", ", & &1.label)}</span></span>
        </button>
        <button
          :if={@chip[:removable] != false}
          type="button"
          id={"#{@id}-remove"}
          class="chip-remove"
          aria-label={@chip[:remove_label] || "Remove"}
          aria-labelledby={!@chip[:remove_label] && "#{@id}-remove #{@id}-name"}
          phx-click={remove_click(@chip[:on_remove], "#{@id}-name")}
          data-chip-remove
        >
          <span class="hero-x-mark size-3" aria-hidden="true"></span>
        </button>
      </div>
      <ul
        id={"#{@id}-values"}
        class="chip-stack-values"
        aria-labelledby={"#{@id}-name"}
        hidden
        phx-mounted={keep_client_attrs(["hidden", "inert", "style"])}
        data-chip-stack-list
      >
        <.chip_value
          :for={{item, j} <- Enum.with_index(@chip.items)}
          chip={@chip}
          item={item}
          id={"#{@id}-value-#{chip_key(item, j)}"}
          index={@index}
          vclass={@vclass}
        />
      </ul>
    </li>
    """
  end

  attr(:chip, :map, required: true)
  attr(:item, :map, required: true)
  attr(:id, :string, required: true)
  attr(:index, :integer, required: true)
  attr(:vclass, :string, required: true)
  attr(:hidden, :boolean, default: false)
  attr(:rest, :global, include: ~w(data-chip-copy))

  # One value of a stack, in the row or flat in the +N popover: its × removes
  # only this value.
  defp chip_value(assigns) do
    ~H"""
    <li
      id={@id}
      class={["badge chip", @vclass]}
      data-tone={@chip[:tone]}
      data-index={@index}
      data-value={@item[:value]}
      data-chip-of={@chip[:value]}
      hidden={@hidden}
      phx-mounted={keep_client_attrs(["hidden"])}
      phx-remove={chip_exit()}
      data-chip-value
      {@rest}
    >
      <span id={"#{@id}-label"} class="chip-label" data-chip-on-remove={remove_command(@item[:on_remove])}>{@item.label}</span>
      <button
        :if={@item[:removable] != false}
        type="button"
        id={"#{@id}-remove"}
        class="chip-remove"
        aria-label={@item[:remove_label] || "Remove"}
        aria-labelledby={!@item[:remove_label] && "#{@id}-remove #{@id}-label"}
        phx-click={remove_click(@item[:on_remove], "#{@id}-label")}
        data-chip-remove
      >
        <span class="hero-x-mark size-3" aria-hidden="true"></span>
      </button>
    </li>
    """
  end

  # A × runs its on_remove from the chip's label, not from the button itself:
  # LiveView adds a clicked button's own `value` ("") to every push it sends,
  # so on_remove's payload reached the server with a stray "value" => "" (a
  # toolbar chip's `%{"key" => key}` read as one value of a stack). A span has
  # no value, so the push carries exactly what on_remove says. An event name
  # becomes JS.push(name), as phx-click would have sent it.
  defp remove_click(nil, _label_id), do: nil
  defp remove_click(_on_remove, label_id), do: JS.exec("data-chip-on-remove", to: "#" <> label_id)

  defp remove_command(name) when is_binary(name), do: JS.push(name)
  defp remove_command(js), do: js

  # ----------------------------------------------------------------------------
  # Reveal
  # ----------------------------------------------------------------------------
  @doc """
  Slides a row open and closed: `grid-template-rows` 0fr ↔ 1fr plus opacity,
  ~180ms ease-out, instant under reduced motion. For rows that appear and
  disappear in place (a filter chip row, an inline alert, a bulk-action bar).
  Closed content is hidden from assistive tech and the tab order.

      <.reveal open={@filters != []}>
        <.chip_row id="active-filters">…</.chip_row>
      </.reveal>

  The server owns `open`: flipping it in an assign animates the row. To toggle
  from the client instead, give the reveal an `id` and point a button at it
  with `data-reveal-toggle` (handled by `shadcn-daisyui.js`, also sets
  `aria-expanded`); pass `client` so LiveView patches keep the toggled state.

      <button type="button" class="btn btn-outline" data-reveal-toggle="more-options" aria-expanded="false">
        More options
      </button>
      <.reveal id="more-options" client>…</.reveal>

  When `open` turns false in the same patch that empties the row, the row
  still collapses around its old content as long as that content is kept
  until the collapse ends: render it unconditionally and let `open` drive the
  reveal. `chip_row/1` keeps removed chips for those 180ms on its own; other
  content removed with `:if` needs a `phx-remove` transition as long as the
  collapse:

      <.reveal open={@saved?}>
        <.alert :if={@saved?} id="saved" phx-remove={JS.transition({"transition-opacity duration-150 ease-out", "opacity-100", "opacity-0"}, time: 180)}>
          Saved
        </.alert>
      </.reveal>

  Spacing belongs inside (`class="pt-4"`), not on the parent (`space-y-*` /
  `gap-*` would keep the gap while closed).

  Without the component:
  `<div class="reveal" data-open><div class="reveal-track"><div>…</div></div></div>`.
  """
  attr(:id, :string, default: nil)
  attr(:open, :boolean, default: false)

  attr(:client, :boolean,
    default: false,
    doc: "the browser owns data-open (data-reveal-toggle / JS.toggle_attribute)"
  )

  attr(:class, :any, default: nil, doc: "classes for the inner content wrapper")
  attr(:rest, :global)
  slot(:inner_block, required: true)

  def reveal(assigns) do
    ~H"""
    <div
      id={@id}
      class="reveal"
      data-open={@open}
      phx-mounted={@client && keep_client_attrs(["data-open"])}
      {@rest}
    >
      <div class="reveal-track"><div class={@class}>{render_slot(@inner_block)}</div></div>
    </div>
    """
  end

  # A chip's DOM id follows its value, so a patch that removes one chip removes
  # that node (index ids would morph every later chip and drop the last one,
  # and the wrong chip would animate out). Values with characters outside an
  # id-safe set get a hash suffix so two values can't share a slug.
  defp chip_key(%{value: value}, _i) when not is_nil(value) do
    value = to_string(value)
    slug = String.replace(value, ~r/[^A-Za-z0-9_-]+/, "-")

    if slug == value,
      do: "v-" <> slug,
      else: "v-#{slug}-#{Integer.to_string(:erlang.phash2(value), 36)}"
  end

  defp chip_key(_chip, i), do: Integer.to_string(i)

  # An inner block's text without the whitespace around it, for a name that goes
  # straight before a colon ("Brands: …"); already escaped by the slot.
  defp slot_text(rendered) do
    rendered
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
    |> String.trim()
    |> Phoenix.HTML.raw()
  end

  defp unique_items(%{items: items} = chip) when is_list(items),
    do: %{chip | items: Enum.uniq_by(items, & &1[:value])}

  defp unique_items(chip), do: chip

  # phx-remove for a chip, its popover copy and the actions: tell the hook to
  # animate the exit, and keep the node for the length of a <.reveal> collapse
  # (180ms) so a reveal closing in the same patch shrinks around it.
  defp chip_exit, do: JS.dispatch("chip-exit") |> JS.transition("chip-exit", time: 180)

  # Attributes the hooks own; a LiveView patch would otherwise reset them.
  defp keep_client_attrs(attrs), do: JS.ignore_attributes(attrs)
end
