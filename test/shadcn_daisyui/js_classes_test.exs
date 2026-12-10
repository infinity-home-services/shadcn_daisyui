defmodule ShadcnDaisyui.JSClassesTest do
  # Apps run Tailwind over the package's lib only (the installer's
  # `@source "../../deps/shadcn_daisyui/lib"`), never over priv/static. So a
  # class the JS puts on an element exists in an app only when the theme CSS
  # defines it, or when something in lib mentions it (Tailwind then
  # generates it). The demo also scans the JS, so it hides the difference: a
  # calendar positioned with `top-0` (0.45.1) and a command palette
  # highlighted with `bg-accent` (0.45.2) looked right in the docs and
  # wrong in apps.
  #
  # This reads every line of the JS that sets or reads classes (classList,
  # className, class="…", the element helpers) and checks each class-like
  # string on it. A class built from a variable on another line isn't seen.
  # A failure: give the element a theme class (a `.thing` rule in
  # shadcn-daisyui.css), not a Tailwind utility. A string flagged that isn't
  # a class goes in @not_classes.
  use ExUnit.Case, async: true

  @root Path.expand("../..", __DIR__)
  @js ~w(priv/static/shadcn-daisyui.js priv/static/shadcn-daisyui-charts.js)
  @css "priv/static/shadcn-daisyui.css"

  for f <- [@css | @js], do: @external_resource(Path.join(@root, f))

  # one class from each way the JS sets a class
  @seen ~w(cal-caption is-active dt-facet-separator alert-dialog-header chart-tooltip hidden)

  # strings on class lines that are not classes
  @not_classes MapSet.new([])

  @context ~r/classList\.|className|class=|setAttribute\("class"|\bmake\(|\bel\(/
  @literal ~r/"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)'/
  @class_like ~r/^[a-z!][a-z0-9:\/\[\]\.%_#!-]*$/

  defp theme_classes do
    @root
    |> Path.join(@css)
    |> File.read!()
    |> String.replace(~r/\/\*.*?\*\//s, "")
    |> then(&Regex.scan(~r/\.((?:\\.|[\w-])+)/, &1, capture: :all_but_first))
    |> Enum.map(fn [c] -> String.replace(c, ~r/\\(.)/, "\\1") end)
    |> MapSet.new()
  end

  # roughly what Tailwind extracts from lib: every run of class characters
  defp lib_tokens do
    Path.wildcard(Path.join(@root, "lib/**/*.{ex,exs,heex}"))
    |> Enum.flat_map(fn f ->
      Regex.scan(~r/[\w\-:\/\.\[\]%#!]+/, File.read!(f)) |> List.flatten()
    end)
    |> Enum.flat_map(&[&1, String.trim_trailing(&1, ".") |> String.trim_trailing(":")])
    |> MapSet.new()
  end

  defp class_strings(file) do
    @root
    |> Path.join(file)
    |> File.read!()
    |> String.split("\n")
    |> Enum.with_index(1)
    |> Enum.filter(fn {line, _} -> Regex.match?(@context, line) end)
    |> Enum.flat_map(fn {line, n} ->
      for [_ | groups] <- Regex.scan(@literal, line),
          s = Enum.find(groups, "", &(&1 != "")),
          part <- class_attr_values(s),
          token <- String.split(part),
          class?(token),
          do: {token, "#{Path.basename(file)}:#{n}"}
    end)
  end

  # inside an HTML string, only its class="…" values
  defp class_attr_values(s) do
    case Regex.scan(~r/class=\\?"([^"\\]*)/, s, capture: :all_but_first) do
      [] -> [s]
      found -> List.flatten(found)
    end
  end

  defp class?(token) do
    Regex.match?(@class_like, token) and
      not String.starts_with?(token, ["data-", "aria-"]) and
      not Regex.match?(~r/^[a-z]+\[/, token)
  end

  test "every class the JS sets exists in an app: a theme rule, or mentioned in lib" do
    theme = theme_classes()
    lib = lib_tokens()

    missing =
      @js
      |> Enum.flat_map(&class_strings/1)
      |> Enum.reject(fn {t, _} ->
        MapSet.member?(theme, t) or MapSet.member?(lib, t) or MapSet.member?(@not_classes, t)
      end)
      |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))

    assert missing == %{},
           "classes set by the JS that apps don't generate (use a theme class instead):\n" <>
             Enum.map_join(missing, "\n", fn {t, at} -> "  #{t}  (#{Enum.join(at, ", ")})" end)
  end

  test "the check sees the JS's classes" do
    found = @js |> Enum.flat_map(&class_strings/1) |> MapSet.new(&elem(&1, 0))

    for c <- @seen, do: assert(MapSet.member?(found, c), "#{c} not found")
  end
end
