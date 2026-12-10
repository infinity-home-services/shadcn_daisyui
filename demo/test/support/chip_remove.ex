defmodule ShadcnDaisyuiDemoWeb.ChipRemove do
  @moduledoc """
  Clicks a chip's × as the browser runs it. The × execs the push its chip's
  label holds (`data-chip-on-remove`), and `Phoenix.LiveViewTest` doesn't run
  `JS.exec`, so this follows it and sends that push.
  """

  import Phoenix.LiveViewTest

  def click_chip_remove(view, selector) do
    [click] = view |> element(selector) |> render() |> attribute("phx-click")
    [["exec", %{"attr" => attr, "to" => to}]] = JSON.decode!(click)
    [command] = view |> element(to) |> render() |> attribute(attr)
    [["push", %{"event" => event} = args]] = JSON.decode!(command)
    value = args["value"] || %{}

    case args["target"] do
      nil -> render_click(view, event, value)
      target -> view |> with_target(target) |> render_click(event, value)
    end
  end

  defp attribute(html, name), do: html |> LazyHTML.from_fragment() |> LazyHTML.attribute(name)
end
