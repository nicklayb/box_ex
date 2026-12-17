defmodule Box.Queue do
  @moduledoc """
  Queue data structure
  """

  @type t :: :queue.queue()

  @doc "Initializes a Queue"
  @spec new() :: t()
  def new, do: :queue.new()

  @doc "Inserts in a queue"
  @spec insert(t(), any()) :: t()
  def insert(queue, item) do
    :queue.in(item, queue)
  end

  @doc "Retrieves the next element"
  @spec out(t()) :: {:empty, t()} | {{:value, any()}, t()}
  def out(queue) do
    :queue.out(queue)
  end
end
