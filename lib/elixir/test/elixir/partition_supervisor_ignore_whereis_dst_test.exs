Code.require_file("test_helper.exs", __DIR__)

defmodule PartitionSupervisorIgnoreWhereisDstTest do
  use ExUnit.Case, async: true

  defmodule IgnoreChild do
    def child_spec(opts), do: %{id: __MODULE__, start: {__MODULE__, :start_link, [opts]}}
    def start_link(_), do: :ignore
  end

  test "GenServer.whereis/1 returns nil instead of raising ArgumentError when partition child returns :ignore", config do
    {:ok, _} = PartitionSupervisor.start_link(name: config.test, partitions: 2, child_spec: IgnoreChild)
    assert GenServer.whereis({:via, PartitionSupervisor, {config.test, 0}}) == nil
    assert PartitionSupervisor.whereis_name({config.test, 1}) == :undefined
  end
end
