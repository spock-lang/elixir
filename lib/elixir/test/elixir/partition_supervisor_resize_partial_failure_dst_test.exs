Code.require_file("test_helper.exs", __DIR__)

defmodule PartitionSupervisorResizePartialFailureDstTest do
  use ExUnit.Case, async: true

  defmodule FlakyChild do
    use GenServer
    def start_link(opts), do: GenServer.start_link(__MODULE__, opts)
    def init(opts) do
      if opts[:partition] == 2 and :atomics.get(opts[:flag], 1) == 1 do
        {:stop, :transient_boom}
      else
        {:ok, opts}
      end
    end
  end

  test "partial failure during upward resize!/2 keeps ETS partition count consistent and allows retry", config do
    flag = :atomics.new(1, [])
    {:ok, _} =
      PartitionSupervisor.start_link(
        name: config.test,
        partitions: 4,
        child_spec: {FlakyChild, [flag: flag]},
        with_arguments: fn [opts], p -> [Keyword.put(opts, :partition, p)] end
      )

    assert PartitionSupervisor.resize!(config.test, 1) == 4
    :atomics.put(flag, 1, 1)

    assert_raise RuntimeError, ~r/cannot restart partition 2/, fn ->
      PartitionSupervisor.resize!(config.test, 4)
    end

    assert PartitionSupervisor.partitions(config.test) == PartitionSupervisor.count_children(config.test).active

    :atomics.put(flag, 1, 0)
    assert PartitionSupervisor.resize!(config.test, 4) == 2
    assert PartitionSupervisor.partitions(config.test) == 4
    assert PartitionSupervisor.count_children(config.test).active == 4
  end
end
