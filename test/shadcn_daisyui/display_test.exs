defmodule ShadcnDaisyui.Components.DisplayTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import ShadcnDaisyui.Components.Display

  defp render(template) do
    template |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()
  end

  defp count(html, substring) do
    html |> String.split(substring) |> length() |> Kernel.-(1)
  end

  # A chip's × runs on_remove (here an event name) from its label: the button
  # execs the label's data-chip-on-remove, which pushes the event
  defp removes?(html, button_id, label_id, event) do
    button =
      ~r/id="#{button_id}"[^>]*phx-click="\[\[&quot;exec&quot;,\{&quot;to&quot;:&quot;##{label_id}&quot;,&quot;attr&quot;:&quot;data-chip-on-remove&quot;\}\]\]"/s

    label =
      ~r/id="#{label_id}"[^>]*data-chip-on-remove="\[\[&quot;push&quot;,\{&quot;event&quot;:&quot;#{event}&quot;\}\]\]"/s

    html =~ button and html =~ label
  end

  describe "accordion/1" do
    test "single mode renders radios named after the id" do
      assigns = %{}

      html =
        render(~H"""
        <.accordion id="faq">
          <:section title="Is it accessible?" open>Yes.</:section>
          <:section title="Is it styled?">Also yes.</:section>
        </.accordion>
        """)

      assert count(html, ~s(type="radio")) == 2
      assert count(html, ~s(name="faq")) == 2
      refute html =~ ~s(type="checkbox")
      assert html =~ "collapse collapse-arrow"
      assert html =~ "Is it accessible?"
      assert html =~ "collapse-title"
      assert html =~ "collapse-content"
      assert count(html, "checked") == 1
    end

    test "multiple mode renders checkboxes without a shared name" do
      assigns = %{}

      html =
        render(~H"""
        <.accordion id="faq" multiple>
          <:section title="One">1</:section>
          <:section title="Two">2</:section>
        </.accordion>
        """)

      assert count(html, ~s(type="checkbox")) == 2
      refute html =~ ~s(type="radio")
      refute html =~ ~s(name="faq")
    end

    # Other apps depend on this output: an accordion without <:header> or flush
    # must render byte-for-byte as it did before those opt-ins existed (0.16.1).
    test "without header or flush renders exactly the 0.16.1 markup" do
      assigns = %{}

      html =
        render(~H"""
        <.accordion id="faq" class="max-w-lg">
          <:section title="One" open>1</:section>
          <:section title="Two">2</:section>
        </.accordion>
        """)

      assert html ==
               ~s(<div class="card w-full max-w-lg">\n  <div class="card-body py-1">\n    ) <>
                 ~s(<div class="collapse collapse-arrow">\n      <input type="radio" name="faq" checked>\n      ) <>
                 ~s(<div class="collapse-title">One</div>\n      <div class="collapse-content">1</div>\n    ) <>
                 ~s(</div><div class="collapse collapse-arrow">\n      <input type="radio" name="faq">\n      ) <>
                 ~s(<div class="collapse-title">Two</div>\n      <div class="collapse-content">2</div>\n    ) <>
                 ~s(</div>\n  </div>\n</div>)

      html =
        render(~H"""
        <.accordion id="faq" multiple>
          <:section title="One">1</:section>
        </.accordion>
        """)

      assert html ==
               ~s(<div class="card w-full ">\n  <div class="card-body py-1">\n    ) <>
                 ~s(<div class="collapse collapse-arrow">\n      <input type="checkbox">\n      ) <>
                 ~s(<div class="collapse-title">One</div>\n      <div class="collapse-content">1</div>\n    ) <>
                 ~s(</div>\n  </div>\n</div>)
    end

    test "header renders above the rows inside the same card" do
      assigns = %{}

      html =
        render(~H"""
        <.accordion id="faq">
          <:header><h3>Timeline</h3></:header>
          <:section title="One">1</:section>
        </.accordion>
        """)

      assert html =~ ~s(<div class="card w-full )
      assert html =~ ~s(<div class="card-body accordion-header pb-2">)
      assert html =~ ~s(<div class="card-body pt-0 pb-1">)
      refute html =~ "accordion-flush"
      [header, rows] = String.split(html, "card-body pt-0")
      assert header =~ "<h3>Timeline</h3>"
      assert rows =~ "collapse-title"
    end

    test "flush runs the rows edge to edge, with or without a header" do
      assigns = %{}

      html =
        render(~H"""
        <.accordion id="tl" flush multiple>
          <:header><h3>Timeline</h3></:header>
          <:section title="Inquiry received" open>1</:section>
          <:section title="Estimate sent">2</:section>
        </.accordion>
        """)

      assert html =~ ~s(<div class="card w-full accordion-flush">)
      assert html =~ ~s(<div class="card-body accordion-header )
      refute html =~ "pb-2"
      assert html =~ ~s(<div class="accordion-rows">)
      refute html =~ "card-body py-1"
      refute html =~ "card-body pt-0"
      assert count(html, ~s(type="checkbox")) == 2
      assert count(html, "checked") == 1

      html =
        render(~H"""
        <.accordion id="tl" flush>
          <:section title="One">1</:section>
        </.accordion>
        """)

      assert html =~ ~s(<div class="card w-full accordion-flush">)
      refute html =~ "accordion-header"
      assert html =~ ~s(<div class="accordion-rows">)
      assert count(html, ~s(name="tl")) == 1
    end
  end

  describe "avatar/1" do
    test "with src renders an image" do
      assigns = %{}
      html = render(~H|<.avatar src="/u.png" alt="Jane" fallback="JD" />|)

      assert html =~ ~s(<img src="/u.png" alt="Jane">)
      refute html =~ "avatar-placeholder"
      refute html =~ "JD"
    end

    test "without src renders the placeholder fallback" do
      assigns = %{}
      html = render(~H|<.avatar fallback="JD" />|)

      assert html =~ "avatar avatar-placeholder"
      assert html =~ "JD"
      refute html =~ "<img"
      assert html =~ "rounded-full"
      assert html =~ "w-10"
    end

    test "shape and class are configurable" do
      assigns = %{}
      html = render(~H|<.avatar fallback="UI" shape="rounded-lg" class="w-16" />|)

      assert html =~ "rounded-lg text-base w-16"
    end

    test "the initials inherit a size that fits the width" do
      assigns = %{}
      size = fn html -> Regex.run(~r/rounded-full ([^"]*)"/, html) |> List.last() end

      assert size.(render(~H|<.avatar fallback="KU" />|)) == "text-sm w-10"
      assert size.(render(~H|<.avatar fallback="KU" class="w-6" />|)) == "text-[0.625rem] w-6"
      assert size.(render(~H|<.avatar fallback="KU" class="size-8" />|)) == "text-xs size-8"

      assert size.(render(~H|<.avatar fallback="KU" class="w-12 sm:w-6" />|)) ==
               "text-base w-12 sm:w-6"

      assert size.(render(~H|<.avatar fallback="KU" class="w-[30px]" />|)) == "text-sm w-[30px]"
      # the span takes no size of its own, so the wrapper's wins
      refute render(~H|<.avatar fallback="KU" class="w-6" />|) =~ ~s(<span class="text-)
    end

    test "a text size in class wins" do
      assigns = %{}

      assert render(~H|<.avatar fallback="KU" class="w-6 text-xs" />|) =~
               ~r{<div class="rounded-full w-6 text-xs">\s*<span class="font-medium">KU</span>}

      assert render(~H|<.avatar fallback="KU" class={["w-6", "text-[9px]"]} />|) =~
               ~s(class="rounded-full w-6 text-[9px]")

      # a colour isn't a size
      assert render(~H|<.avatar fallback="KU" class="w-6 text-muted-foreground" />|) =~
               "text-[0.625rem] w-6 text-muted-foreground"
    end
  end

  describe "avatar_group/1" do
    test "stacks its children" do
      assigns = %{}

      html =
        render(~H"""
        <.avatar_group>
          <.avatar fallback="AB" />
          <.avatar fallback="CD" />
        </.avatar_group>
        """)

      assert html =~ "avatar-group -space-x-3"
      assert count(html, "avatar-placeholder") == 2
    end
  end

  describe "progress/1" do
    test "renders value and max" do
      assigns = %{}
      html = render(~H|<.progress value={60} />|)

      assert html =~ ~s(<progress class="progress w-full" value="60" max="100">)
    end

    test "custom max" do
      assigns = %{}
      assert render(~H|<.progress value={3} max={5} />|) =~ ~s(value="3" max="5")
    end

    test "omitting value renders an indeterminate bar" do
      assigns = %{}
      refute render(~H|<.progress />|) =~ "value="
    end
  end

  describe "skeleton/1" do
    test "renders with sizing classes" do
      assigns = %{}
      assert render(~H|<.skeleton class="h-4 w-48" />|) =~ ~s(class="skeleton h-4 w-48")
    end

    test "defaults to a full-width line" do
      assigns = %{}
      assert render(~H|<.skeleton />|) =~ "skeleton h-4 w-full"
    end
  end

  describe "spinner/1" do
    test "default has no size class" do
      assigns = %{}
      html = render(~H|<.spinner />|)

      assert html =~ ~s(class="loading loading-spinner )
      refute html =~ "loading-sm"
    end

    test "sizes" do
      for size <- ~w(loading-xs loading-sm loading-lg) do
        assigns = %{size: size}
        assert render(~H|<.spinner size={@size} />|) =~ "loading loading-spinner #{size}"
      end
    end
  end

  describe "toaster/1" do
    test "renders the hidden options section wired to the ShadcnToaster hook" do
      assigns = %{}
      html = render(~H|<.toaster />|)

      assert html =~ ~s(id="toaster")
      assert html =~ ~s(phx-hook="ShadcnToaster")
      assert html =~ ~s(phx-update="ignore")
      assert html =~ "data-sonner-section"
      assert html =~ ~s(data-position="bottom-right")
      # the JS-built top-layer toast region carries the label and live region
      assert html =~ ~r/<section[^>]* hidden/
      refute html =~ "aria-live"
    end

    test "options become data attributes the JS reads" do
      assigns = %{}

      html =
        render(~H"""
        <.toaster position="top-center" rich_colors close_button expand duration={6000} />
        """)

      assert html =~ ~s(data-position="top-center")
      assert html =~ ~s(data-rich-colors="true")
      assert html =~ ~s(data-close-button="true")
      assert html =~ ~s(data-expand="true")
      assert html =~ ~s(data-duration="6000")
    end

    test "sonner's toaster props: theme, offsets, hotkey, toast options as JSON" do
      assigns = %{}

      html =
        render(~H"""
        <.toaster
          toaster_id="inbox"
          theme="dark"
          invert
          gap={8}
          duration={:infinity}
          offset={%{bottom: 80, right: "2rem"}}
          mobile_offset={12}
          hotkey={[]}
          dir="rtl"
          swipe_directions={~w(left right)}
          toast_options={%{description_class: "x", classes: %{action_button: "y \"q\""}}}
          class={["toaster", "group"]}
        />
        """)

      assert html =~ ~s(data-toaster-id="inbox")
      # not data-theme: the page's [data-theme] selectors would match it
      assert html =~ ~s(data-toast-theme="dark")
      refute html =~ ~s( data-theme=)
      assert html =~ ~s(data-invert="true")
      assert html =~ ~s(data-gap="8")
      assert html =~ ~s(data-duration="infinity")
      assert html =~ ~s(data-mobile-offset="12px")
      assert html =~ ~s(data-hotkey="")
      assert html =~ ~s(data-dir="rtl")
      assert html =~ ~s(data-swipe-directions="left,right")
      assert html =~ ~s(data-toaster-class="toaster group")

      [_, offset] = Regex.run(~r/data-offset="([^"]*)"/, html)
      assert offset |> unescape() |> JSON.decode!() == %{"bottom" => "80px", "right" => "2rem"}

      [_, options] = Regex.run(~r/data-toast-options="([^"]*)"/, html)
      # snake_case keys arrive camelCased, as sonner names them
      assert options |> unescape() |> JSON.decode!() ==
               %{"descriptionClass" => "x", "classes" => %{"actionButton" => "y \"q\""}}
    end

    test "defaults leave the optional props off" do
      assigns = %{}
      html = render(~H|<.toaster />|)

      assert html =~ ~s(data-toast-theme="auto")
      assert html =~ ~s(data-hotkey="altKey,KeyT")
      refute html =~ "data-offset"
      refute html =~ "data-toast-options"
      refute html =~ "data-toaster-id"
      refute html =~ "<template"
    end

    test "icon slots become templates the JS clones (an empty one hides the icon)" do
      assigns = %{}

      html =
        render(~H"""
        <.toaster>
          <:success_icon><span class="hero-check-badge"></span></:success_icon>
          <:close_icon></:close_icon>
        </.toaster>
        """)

      assert html =~
               ~r/<template data-sonner-icon="success">\s*<span class="hero-check-badge"><\/span>\s*<\/template>/

      assert html =~ ~r/<template data-sonner-icon="close">\s*<\/template>/
      refute html =~ ~s(data-sonner-icon="error")
    end

    test "toast_host/1 (deprecated) still renders a toaster with the old id" do
      assigns = %{}
      html = render(~H|<.toast_host />|)
      assert html =~ ~s(id="toast-host")
      assert html =~ "data-sonner-section"
    end
  end

  defp unescape(attr) do
    attr
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&amp;", "&")
  end

  describe "push_toast/3" do
    defp pushed(socket) do
      [[event, payload]] = socket.private.live_temp.push_events
      {event, payload}
    end

    defp socket do
      %Phoenix.LiveView.Socket{private: %{live_temp: %{}}}
    end

    test "pushes a shadcn:toast event with message, type, and options" do
      {event, payload} =
        socket()
        |> push_toast("Saved",
          type: :success,
          description: "All changes stored",
          action: %{label: "Undo", event: "undo", value: %{id: 1}, extra: :dropped}
        )
        |> pushed()

      assert event == "shadcn:toast"
      assert payload.message == "Saved"
      assert payload.type == "success"
      assert payload.description == "All changes stored"
      assert payload.action == %{label: "Undo", event: "undo", value: %{id: 1}}
      refute Map.has_key?(payload, :cancel)
    end

    test "reload: true makes a button that reloads the page" do
      {_, payload} =
        socket()
        |> push_toast("A new version is available",
          action: %{label: "Reload", reload: true},
          cancel: %{label: "Later", reload: false}
        )
        |> pushed()

      assert payload.action == %{label: "Reload", reload: true}
      assert payload.cancel == %{label: "Later"}
    end

    test "a button with both event and reload raises" do
      assert_raise ArgumentError, ~r/:event or :reload, not both/, fn ->
        push_toast(socket(), "Hi", action: %{label: "Reload", event: "reload", reload: true})
      end

      assert_raise ArgumentError, ~r/cancel button/, fn ->
        push_toast(socket(), "Hi", cancel: %{label: "Reload", event: "x", reload: true})
      end
    end

    test "type defaults to default" do
      {_, payload} = socket() |> push_toast("Hello") |> pushed()
      assert payload.type == "default"
    end

    test "sonner options pass through; classes camelCase, :infinity as a string" do
      {_, payload} =
        socket()
        |> push_toast("Uploading",
          id: "upload",
          type: :loading,
          duration: :infinity,
          rich_colors: true,
          invert: true,
          dismissible: false,
          icon: "hero-sparkles",
          toaster_id: "inbox",
          classes: %{close_button: "a"},
          unknown: :dropped
        )
        |> pushed()

      assert payload.id == "upload"
      assert payload.type == "loading"
      assert payload.duration == "infinity"
      assert payload.rich_colors
      assert payload.invert
      assert payload.dismissible == false
      assert payload.icon == "hero-sparkles"
      assert payload.toaster_id == "inbox"
      assert payload.classes == %{"closeButton" => "a"}
      refute Map.has_key?(payload, :unknown)

      {_, payload} = socket() |> push_toast("Saved", duration: 1000, icon: false) |> pushed()
      assert payload.duration == 1000
      assert payload.icon == false
    end

    test "dismiss one or all" do
      assert {_, %{dismiss: true, id: 7}} = socket() |> push_toast(nil, dismiss: 7) |> pushed()
      assert {_, %{dismiss: true} = all} = socket() |> push_toast(nil, dismiss: true) |> pushed()
      refute Map.has_key?(all, :id)
    end
  end

  describe "item/1" do
    test "renders slots into shadcn data-slot parts" do
      assigns = %{}

      html =
        render(~H"""
        <.item variant="outline" size="sm">
          <:media variant="icon"><span class="hero-shield-check"></span></:media>
          <:title>Two-factor authentication</:title>
          <:description>Verify via email.</:description>
          <:actions><button>Enable</button></:actions>
        </.item>
        """)

      assert html =~ ~s(<div data-slot="item" data-variant="outline" data-size="sm")
      assert html =~ ~s(data-slot="item-media" data-variant="icon")
      assert html =~ ~s(data-slot="item-content")
      assert html =~ ~s(data-slot="item-title">Two-factor authentication)
      assert html =~ ~s(<p data-slot="item-description">Verify via email.)
      assert html =~ ~s(data-slot="item-actions")
      refute html =~ "item-header"
      refute html =~ "item-footer"
    end

    test "defaults to the default variant and size, and omits empty parts" do
      assigns = %{}
      html = render(~H|<.item><:title>Only a title</:title></.item>|)

      assert html =~ ~s(data-variant="default" data-size="default")
      refute html =~ "item-media"
      refute html =~ "item-description"
      refute html =~ "item-actions"
    end

    test "becomes a link with href/navigate/patch" do
      assigns = %{}
      html = render(~H|<.item navigate="/settings"><:title>Settings</:title></.item>|)

      assert html =~ ~s(<a href="/settings")
      assert html =~ ~s(data-phx-link="redirect")
      assert html =~ ~s(data-slot="item")
    end

    test "header and footer render full-width rows" do
      assigns = %{}

      html =
        render(~H"""
        <.item>
          <:header>Header</:header>
          <:title>T</:title>
          <:footer>Footer</:footer>
        </.item>
        """)

      assert html =~ ~s(data-slot="item-header">Header)
      assert html =~ ~s(data-slot="item-footer">Footer)
    end

    test "item_group is a list and item_separator a separator" do
      assigns = %{}

      html =
        render(~H"""
        <.item_group>
          <.item role="listitem"><:title>A</:title></.item>
          <.item_separator />
          <.item role="listitem"><:title>B</:title></.item>
        </.item_group>
        """)

      assert html =~ ~s(role="list" data-slot="item-group")
      assert count(html, ~s(role="listitem")) == 2
      assert html =~ ~s(role="separator")
      assert html =~ ~s(data-slot="item-separator")
    end
  end

  describe "attachment/1" do
    test "renders state, size, orientation and parts" do
      assigns = %{}

      html =
        render(~H"""
        <.attachment state="uploading" size="sm">
          <:media><span class="loading loading-spinner"></span></:media>
          <:title>design-system.zip</:title>
          <:description>Uploading · 64%</:description>
          <:actions>
            <.attachment_action label="Cancel upload">x</.attachment_action>
          </:actions>
        </.attachment>
        """)

      assert html =~
               ~s(data-slot="attachment" data-state="uploading" data-size="sm" data-orientation="horizontal")

      assert html =~ ~s(data-slot="attachment-media" data-variant="icon")
      assert html =~ ~s(data-slot="attachment-title">design-system.zip)
      assert html =~ ~s(data-slot="attachment-description")
      assert html =~ ~s(data-slot="attachment-actions")
      assert html =~ ~s(data-slot="attachment-action")
      assert html =~ ~s(aria-label="Cancel upload")
      assert html =~ ~s(title="Cancel upload")
      assert html =~ ~s(type="button")
    end

    test "defaults to a done, horizontal, default-size tile" do
      assigns = %{}
      html = render(~H|<.attachment><:title>a.pdf</:title></.attachment>|)

      assert html =~ ~s(data-state="done" data-size="default" data-orientation="horizontal")
      refute html =~ "attachment-actions"
      refute html =~ "attachment-trigger"
    end

    test "image media and a labeled full-tile trigger" do
      assigns = %{}

      html =
        render(~H"""
        <.attachment orientation="vertical">
          <:media variant="image"><img src="/a.png" alt="Workspace" /></:media>
          <:trigger label="Preview workspace.png" phx-click="preview" />
        </.attachment>
        """)

      assert html =~ ~s(data-orientation="vertical")
      assert html =~ ~s(data-slot="attachment-media" data-variant="image")
      assert html =~ ~s(data-slot="attachment-trigger")
      assert html =~ ~s(aria-label="Preview workspace.png")
      assert html =~ ~s(phx-click="preview")
      refute html =~ ~s( label="Preview)
    end

    test "attachment_group wraps tiles" do
      assigns = %{}

      html =
        render(
          ~H|<.attachment_group><.attachment><:title>a</:title></.attachment></.attachment_group>|
        )

      assert html =~ ~s(data-slot="attachment-group")
    end
  end

  describe "chip_row/1" do
    test "renders removable chips with the hook and a hidden copy each" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="filters" aria_label="Active filters">
          <:chip value="status:todo" on_remove="remove">Status: Todo</:chip>
          <:chip value="label:bug">Label: Bug</:chip>
        </.chip_row>
        """)

      assert html =~ ~s(phx-hook="ShadcnChipRow")
      assert html =~ ~s(role="group")
      assert html =~ ~s(aria-label="Active filters")
      assert length(Regex.scan(~r/data-chip[\s>]/, html)) == 2
      assert count(html, "data-chip-copy") == 2
      assert count(html, "badge chip badge-secondary") == 4
      assert html =~ ~s(data-value="status:todo")
      # the × runs on_remove from the chip's label (see the test below)
      assert html =~
               ~r/data-chip-on-remove="\[\[&quot;push&quot;,\{&quot;event&quot;:&quot;remove&quot;\}\]\]"/

      assert count(html, "data-chip-remove") == 4
      # the remove button is named "Remove" + the chip label
      assert html =~ ~r/aria-labelledby="(filters-chip-v-status-todo-\w+)-remove \1-label"/
      assert html =~ ~r/id="filters-chip-v-status-todo-\w+-label"/
      assert html =~ ~s(aria-controls="filters-overflow")
      assert html =~ ~s(data-more-label="Show {count} more")
    end

    # A <button>'s click sends LiveView its own `value` ("") along with the
    # push, so a toolbar chip's `%{"key" => key}` arrived with "value" => ""
    # and read as one value of a stack. Every × runs on_remove from its label
    # (a span, which has no value), so the push carries only what it says.
    test "every × runs its on_remove from a span, never from the button" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="x" aria_label="Active filters">
          <:chip value="owner" on_remove={Phoenix.LiveView.JS.push("dt:unfilter", value: %{key: "owner"})}>
            Pat Lee
          </:chip>
          <:chip
            value="brands"
            on_remove="clear_brands"
            items={[
              %{value: "a", label: "Acme", on_remove: Phoenix.LiveView.JS.push("dt:unfilter", value: %{key: "brands", value: "a"})},
              %{value: "b", label: "Bolt", on_remove: Phoenix.LiveView.JS.push("dt:unfilter", value: %{key: "brands", value: "b"})}
            ]}
          >
            Brands
          </:chip>
        </.chip_row>
        """)

      doc = LazyHTML.from_fragment(html)
      buttons = LazyHTML.query(doc, "[data-chip-remove]")
      # the owner chip and its +N copy, the stack's ×, its two values and their flat +N copies
      assert Enum.count(buttons) == 7

      pushes =
        for button <- buttons do
          [phx_click] = LazyHTML.attribute(button, "phx-click")

          assert [["exec", %{"attr" => "data-chip-on-remove", "to" => "#" <> label_id}]] =
                   JSON.decode!(phx_click)

          label = LazyHTML.query(doc, "#" <> label_id)
          assert LazyHTML.tag(label) == ["span"]
          [command] = LazyHTML.attribute(label, "data-chip-on-remove")
          assert [["push", %{"event" => event} = args]] = JSON.decode!(command)
          {event, args["value"]}
        end

      assert Enum.count(pushes, &(&1 == {"dt:unfilter", %{"key" => "owner"}})) == 2
      assert Enum.count(pushes, &(&1 == {"clear_brands", nil})) == 1

      assert Enum.count(pushes, &(&1 == {"dt:unfilter", %{"key" => "brands", "value" => "a"}})) ==
               2

      assert Enum.count(pushes, &(&1 == {"dt:unfilter", %{"key" => "brands", "value" => "b"}})) ==
               2
    end

    test "remove_label, removable and variant" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="r" variant="outline">
          <:chip remove_label="Remove Olivia">olivia@example.com</:chip>
          <:chip removable={false}>Locked</:chip>
        </.chip_row>
        """)

      assert html =~ ~s(aria-label="Remove Olivia")
      refute html =~ ~s(aria-labelledby="r-chip-0-remove)
      # chip 1 has no remove button in the row or the copy
      refute html =~ "r-chip-1-remove"
      refute html =~ "r-copy-1-remove"
      assert html =~ "badge chip badge-outline"
    end

    test "actions render in a trailing container" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="f">
          <:chip>A</:chip>
          <:action><button type="button" data-chip-row-clear>Clear all</button></:action>
        </.chip_row>
        """)

      assert html =~ "data-chip-row-actions"
      assert html =~ "Clear all"
    end

    test "chips are keyed by value and animate out through phx-remove" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="k">
          <:chip value="bug">Bug</:chip>
          <:chip value="status:open">Open</:chip>
          <:chip value="status-open">Open too</:chip>
          <:chip>No value</:chip>
          <:action><button type="button">Clear all</button></:action>
        </.chip_row>
        """)

      # id-safe values are used as-is; others get a hash so slugs can't collide
      assert html =~ ~s(id="k-chip-v-bug-label")
      assert html =~ ~s(id="k-copy-v-bug-label")
      assert html =~ ~s(id="k-chip-v-status-open-label")
      assert [_] = Regex.scan(~r/id="k-chip-v-status-open-\w+-label"/, html)
      # no value: index key
      assert html =~ ~s(id="k-chip-3-label")
      # every chip, copy and the actions dispatch chip-exit and hold 180ms
      assert count(html, "chip-exit") == 2 * 9
      assert html =~ "&quot;time&quot;:180"
    end
  end

  describe "chip_row/1 stacks" do
    defp stack_row(assigns \\ %{}) do
      render(~H"""
      <.chip_row id="f">
        <:chip
          value="brands"
          on_remove="clear_brands"
          removable={assigns[:removable] != false}
          items={[
            %{value: "acme", label: "Acme sandbox", on_remove: "rm_acme"},
            %{value: "northwind", label: "Northwind", on_remove: "rm_northwind"},
            %{value: "ps", label: "Northwind sandbox", on_remove: "rm_ps", removable: assigns[:last] != false}
          ]}
        >
          Brands
        </:chip>
        <:chip value="plan" on_remove="clear_plan" items={[%{value: "a", label: "A"}, %{value: "b", label: "B"}]}>
          Plan
        </:chip>
        <:chip value="one" on_remove="clear_one" items={[%{value: "x", label: "Only one", on_remove: "rm_x"}]}>
          Ignored
        </:chip>
        <:chip value="plain" on_remove="clear_plain">Plain</:chip>
      </.chip_row>
      """)
    end

    test "two or more items: the first name, a count, an edge per extra value (at most two)" do
      html = stack_row()

      assert count(html, "data-chip-stack") == count(html, "data-chip-stack-") + 2
      assert html =~ ~r/data-edges="2"[^>]*data-chip /s
      assert html =~ ~r/data-edges="1"[^>]*data-chip /s
      assert html =~ ~r/data-chip-stack-name[^>]*>Acme sandbox</
      assert html =~ ~r/data-chip-stack-count[^>]*>\+2</
      assert html =~ ~r/data-chip-stack-count[^>]*>\+1</
    end

    test "the opener is a real button named with the filter and its values" do
      html = stack_row()

      assert html =~
               ~r/<button[^>]*type="button"[^>]*id="f-chip-v-brands-open"[^>]*aria-expanded="false"[^>]*aria-controls="f-chip-v-brands-values"/s

      assert html =~
               ~r/id="f-chip-v-brands-name"[^>]*>Brands<\/span>: <span data-chip-stack-values>Acme sandbox, Northwind, Northwind sandbox</

      # the values are in the row, hidden, and keep what the hook sets; the
      # row's one popover is +N's panel
      assert html =~ ~r/<ul[^>]*id="f-chip-v-brands-values"[^>]*hidden/s
      assert count(html, "popover=") == 1
      assert html =~ ~r/id="f-overflow"[^>]*popover="manual"/s
      assert html =~ "&quot;aria-expanded&quot;"
      assert html =~ "&quot;inert&quot;"
    end

    test "the stack's × clears the filter; each value's × removes that value" do
      html = stack_row()

      assert html =~
               ~r/id="f-chip-v-brands-remove"[^>]*aria-labelledby="f-chip-v-brands-remove f-chip-v-brands-name"/s

      assert removes?(html, "f-chip-v-brands-remove", "f-chip-v-brands-name", "clear_brands")

      assert html =~
               ~r/id="f-chip-v-brands-value-v-acme-remove"[^>]*aria-labelledby="f-chip-v-brands-value-v-acme-remove f-chip-v-brands-value-v-acme-label"/s

      assert removes?(
               html,
               "f-chip-v-brands-value-v-acme-remove",
               "f-chip-v-brands-value-v-acme-label",
               "rm_acme"
             )

      assert html =~
               ~r/id="f-chip-v-brands-value-v-acme-label" class="chip-label"[^>]*>Acme sandbox</
    end

    test "removable={false} hides only the stack's ×; an item's removable: false hides its own" do
      html = stack_row(%{removable: false, last: false})

      refute html =~ ~s(id="f-chip-v-brands-remove")
      assert html =~ ~s(id="f-chip-v-brands-value-v-acme-remove")
      refute html =~ ~s(id="f-chip-v-brands-value-v-ps-remove")
    end

    test "one item is a normal chip showing that item; no items is as before" do
      html = stack_row()

      assert html =~ ~r/id="f-chip-v-one-label"\s+class="chip-label"[^>]*>\s*Only one\s*</
      refute html =~ "Ignored"
      assert removes?(html, "f-chip-v-one-remove", "f-chip-v-one-label", "clear_one")
      assert html =~ ~r/id="f-chip-v-plain-label"\s+class="chip-label"[^>]*>\s*Plain\s*</
      refute html =~ "f-chip-v-one-open"
      refute html =~ "f-chip-v-plain-open"
    end

    test "in the +N popover a stack's values show flat, keyed by value, no popover inside" do
      html = stack_row()
      # what the panel (itself a popover) holds
      overflow =
        html
        |> String.split(~s(id="f-overflow"))
        |> Enum.at(1)
        |> String.split(">", parts: 2)
        |> Enum.at(1)

      assert overflow =~ ~r/id="f-copy-v-brands-v-acme"[^>]*data-chip-value[^>]*data-chip-copy/s

      assert removes?(
               overflow,
               "f-copy-v-brands-v-ps-remove",
               "f-copy-v-brands-v-ps-label",
               "rm_ps"
             )

      assert overflow =~ ~s(id="f-copy-v-one")
      refute overflow =~ "data-chip-stack"
      refute overflow =~ "popover="
    end

    test "duplicate item values render once" do
      assigns = %{}

      html =
        render(~H"""
        <.chip_row id="d">
          <:chip value="a" items={[%{value: 1, label: "One"}, %{value: 1, label: "One"}, %{value: 2, label: "Two"}]}>A</:chip>
        </.chip_row>
        """)

      assert count(html, ~s(id="d-chip-v-a-value-v-1")) == 1
      assert html =~ ~r/data-chip-stack-count[^>]*>\+1</
    end
  end

  describe "reveal/1" do
    test "closed by default, data-open when open, content in the track" do
      assigns = %{}
      closed = render(~H|<.reveal>Row</.reveal>|)
      open = render(~H|<.reveal open class="pt-3">Row</.reveal>|)

      assert closed =~ ~s(class="reveal")
      refute closed =~ "data-open"
      assert closed =~ ~s(class="reveal-track")
      refute closed =~ "phx-mounted"
      assert open =~ "data-open"
      assert open =~ ~s(<div class="pt-3">Row</div>)
    end

    test "client reveals keep the browser-owned data-open across patches" do
      assigns = %{}
      html = render(~H|<.reveal id="more" client>Row</.reveal>|)

      assert html =~ ~s(id="more")
      assert html =~ "phx-mounted"
      assert html =~ "ignore_attrs"
      assert html =~ "data-open"
    end
  end

  describe "empty/1" do
    test "a card: the icon in its circle, the title, the line and the actions" do
      assigns = %{}

      html =
        render(~H"""
        <.empty icon="hero-document-text" title="No invoices yet">
          Invoices you send show up here.
          <:actions><button id="new">New invoice</button></:actions>
        </.empty>
        """)

      assert html =~ ~s(<div class="empty-state " data-variant="card">)
      assert html =~ ~s(<div class="empty-state-media" aria-hidden="true">)
      assert html =~ ~s(<span class="hero-document-text size-5"></span>)
      assert html =~ ~s(<p class="empty-state-title">No invoices yet</p>)
      assert html =~ ~r/<div class="empty-state-description">\s*Invoices you send show up here./

      assert html =~
               ~s(<div class="empty-state-actions"><button id="new">New invoice</button></div>)
    end

    test "plain, inside a table or card" do
      assigns = %{}
      html = render(~H|<.empty variant="plain" title="Nothing" />|)

      assert html =~ ~s(data-variant="plain")
      refute html =~ "empty-state-media"
      refute html =~ "empty-state-description"
      refute html =~ "empty-state-actions"
    end

    test "media replaces the icon in the circle" do
      assigns = %{}

      html =
        render(~H"""
        <.empty icon="hero-inbox" title="T"><:media><svg id="art"></svg></:media></.empty>
        """)

      assert html =~ ~r/empty-state-media" aria-hidden="true">\s*<svg id="art"><\/svg>/
      refute html =~ "hero-inbox"
    end
  end
end
