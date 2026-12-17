defmodule Box.Timer do
  @doc "Returns current system time"
  @spec now() :: non_neg_integer()
  def now, do: System.system_time(:millisecond)
end
