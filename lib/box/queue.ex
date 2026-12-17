defmodule Box.Queue do
  @moduledoc """
  Queue data structure
  """

  @type t :: :queue.queue()

  @doc """
  Initializes a Queue

  ## Examples

      iex> Box.Queue.new() |> Box.Queue.out() |> elem(0)
      :empty
  """
  @spec new() :: t()
  def new, do: :queue.new()

  @doc """
  Inserts in a queue

  ## Examples

      iex> queue = Box.Queue.insert(Box.Queue.new(), "Homer")
      iex> {{:value, item}, _queue} = Box.Queue.out(queue)
      iex> item
      "Homer"
  """
  @spec insert(t(), any()) :: t()
  def insert(queue, item) do
    :queue.in(item, queue)
  end

  @doc """
  Retrieves the next element, in insertion order

  ## Examples

      iex> queue = Box.Queue.new() |> Box.Queue.insert("Homer") |> Box.Queue.insert("Marge")
      iex> {{:value, first_item}, queue} = Box.Queue.out(queue)
      iex> {{:value, second_item}, queue} = Box.Queue.out(queue)
      iex> {first_item, second_item, Box.Queue.out(queue) |> elem(0)}
      {"Homer", "Marge", :empty}
  """
  @spec out(t()) :: {:empty, t()} | {{:value, any()}, t()}
  def out(queue) do
    :queue.out(queue)
  end
end
