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
  #     setup_all do: ShadcnDaisyui.ChromeSlots.reserve()
  #
  # The module waits there, then its tests share that slot without waiting.
  # A slot's lock is held per owner, the process running the module: ExUnit
  # spawns the setup_all process and each test from it, one test at a time.

  def reserve do
    owner = owner()
    :persistent_term.put({__MODULE__, owner}, acquire(owner))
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

  defp owner do
    {:parent, parent} = Process.info(self(), :parent)
    parent
  end

  # The owner's reserved slot first: it's always free to the owner.
  defp acquire(owner) do
    slots = Enum.uniq([:persistent_term.get({__MODULE__, owner}, 1) | Enum.to_list(1..@slots)])

    Enum.find(slots, &:global.set_lock({{__MODULE__, &1}, owner}, [node()], 0)) ||
      (Process.sleep(25) && acquire(owner))
  end
end

ExUnit.start()
