defmodule Box.Zipper do
  @moduledoc """
  Data structure that zips over a single data
  """
  alias Box.Zipper

  defstruct previous: [], next: [], current: nil

  @type t :: %Zipper{previous: list(), next: list(), current: any()}

  defguardp is_cont_or_reset(cont_or_reset) when cont_or_reset in ~w(cont reset)a

  @doc """
  Creates a zipper

  ## Examples

      iex> Box.Zipper.new(["Homer", "Marge", "Bart"])
      %Box.Zipper{previous: [], current: "Homer", next: ["Marge", "Bart"]}
  """
  @spec new(nonempty_list()) :: t()
  def new([current | next]) do
    %Zipper{next: next, current: current}
  end

  def new([]), do: raise(ArgumentError, message: "List must not be empty")

  @type move_result :: {:cont, t()} | {:reset, t()}

  @doc """
  Moves the zipper to the next element, going back to the first one
  (flagged as `:reset`) once the end is reached.

  ## Examples

      iex> {:cont, zipper} = Box.Zipper.next(Box.Zipper.new(["Homer", "Marge"]))
      iex> Box.Zipper.current(zipper)
      "Marge"
      iex> {:reset, zipper} = Box.Zipper.next(zipper)
      iex> Box.Zipper.current(zipper)
      "Homer"
  """
  @spec next(t() | move_result()) :: move_result()
  def next(%Zipper{previous: previous, current: current, next: []}) do
    [current | next] = Enum.reverse([current | previous])
    {:reset, %Zipper{next: next, previous: [], current: current}}
  end

  def next(%Zipper{previous: previous, current: current, next: [new_current | next]}) do
    {:cont, %Zipper{previous: [current | previous], current: new_current, next: next}}
  end

  def next({cont_or_reset, %Zipper{} = zipper}) when is_cont_or_reset(cont_or_reset) do
    next(zipper)
  end

  @doc """
  Moves the zipper back to the previous element, wrapping to the last one
  when already on the first element.

  ## Examples

      iex> {:cont, zipper} = Box.Zipper.previous(Box.Zipper.new(["Homer", "Marge", "Bart"]))
      iex> Box.Zipper.current(zipper)
      "Bart"
  """
  @spec previous(t() | move_result()) :: move_result()
  def previous(%Zipper{previous: [], current: current, next: next}) do
    [current | previous] = Enum.reverse([current | next])

    {:cont, %Zipper{previous: previous, current: current, next: []}}
  end

  def previous(%Zipper{previous: [new_current | previous], current: current, next: next}) do
    case %Zipper{previous: previous, current: new_current, next: [current | next]} do
      %Zipper{previous: []} = zipper -> {:reset, zipper}
      %Zipper{} = zipper -> {:cont, zipper}
    end
  end

  def previous({cont_or_reset, %Zipper{} = zipper}) when is_cont_or_reset(cont_or_reset) do
    previous(zipper)
  end

  @doc """
  Gets current element

  ## Examples

      iex> Box.Zipper.current(Box.Zipper.new(["Homer", "Marge"]))
      "Homer"
  """
  @spec current(t()) :: any()
  def current(%Zipper{current: current}) do
    current
  end

  @doc """
  Resets the zipper to its initial state

  ## Examples

      iex> zipper = Box.Zipper.new(["Homer", "Marge", "Bart"])
      iex> {:cont, moved_zipper} = Box.Zipper.next(zipper)
      iex> Box.Zipper.reset(moved_zipper) == zipper
      true
  """
  @spec reset(t()) :: t()
  def reset(%Zipper{previous: []} = zipper) do
    zipper
  end

  def reset(zipper) do
    case next(zipper) do
      {:cont, new_zipper} ->
        reset(new_zipper)

      {:reset, new_zipper} ->
        new_zipper
    end
  end

  @doc """
  Returns an ordered list, the current element being tagged as `{:current, element}`

  ## Examples

      iex> {:cont, zipper} = Box.Zipper.next(Box.Zipper.new(["Homer", "Marge", "Bart"]))
      iex> Box.Zipper.to_ordered_list(zipper)
      ["Homer", {:current, "Marge"}, "Bart"]
  """
  @spec to_ordered_list(t()) :: [any() | {:current, any()}]
  def to_ordered_list(%Zipper{previous: previous, next: next, current: current}) do
    Enum.reverse(previous) ++ [{:current, current} | next]
  end
end
