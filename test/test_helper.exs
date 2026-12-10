# The package has no JSON dependency; rendering %Phoenix.LiveView.JS{}
# attributes (flash close, row_click, …) goes through Phoenix.json_library().
# Point it at the JSON module that ships with Elixir >= 1.18.
Application.put_env(:phoenix, :json_library, JSON)

defmodule ShadcnDaisyui.ChromeSlots do
  @moduledoc false
  # The *_browser_test files each run a page in headless Chrome. Eight at once
  # on a 4-core CI runner starve each other past the harness's timeout, so
  # they share a few slots: half the schedulers, at least two.
  @slots max(2, div(System.schedulers_online(), 2))
  #
  # A test's 60s timeout covers its whole body, so a test that waits for a slot
  # there can time out when many browser files queue at once. A file that runs
  # Chrome inside its tests reserves a slot in `setup_all` instead, which has
  # no timeout and whose process lives until the module's tests are done:
  #
  #     setup_all do: ShadcnDaisyui.ChromeSlots.reserve(__MODULE__)
  #
  # The module waits there, then its tests (ExUnit runs one module's tests one
  # at a time) share that slot without waiting. A slot's lock is held per
  # owner: the reserving module, or the calling process when nothing reserved.

  def reserve(module) do
    Process.put({__MODULE__, :owner}, module)
    :persistent_term.put({__MODULE__, module}, acquire(module))
    :ok
  end

  def run(fun) do
    owner = owner()
    slot = acquire(owner)

    try do
      fun.()
    after
      :global.del_lock({{__MODULE__, slot}, owner}, [node()])
    end
  end

  # setup_all after reserve/1: the module; a test: ExUnit labels its process
  # {module, test name}; anything else: the process itself.
  defp owner do
    case {Process.get({__MODULE__, :owner}), Process.get_label()} do
      {nil, {module, _test}} when is_atom(module) -> module
      {nil, _} -> self()
      {module, _} -> module
    end
  end

  # The owner's reserved slot first: it's always free to the owner.
  defp acquire(owner) do
    slots = Enum.uniq([:persistent_term.get({__MODULE__, owner}, 1) | Enum.to_list(1..@slots)])

    Enum.find(slots, &:global.set_lock({{__MODULE__, &1}, owner}, [node()], 0)) ||
      (Process.sleep(25) && acquire(owner))
  end
end

ExUnit.start()
