defmodule Box.Support.CitizenFilter do
  @moduledoc """
  Example data filter used by `Box.DataFilter` doctests. Filters
  citizens by name and town, accumulating into a plain map.
  """
  use Box.DataFilter,
    fields: [
      name: [],
      town: [default: "Springfield"]
    ]

  @impl Box.DataFilter
  def cast(%Filter{}, _key, ""), do: nil
  def cast(%Filter{}, _key, value), do: value

  @impl Box.DataFilter
  def apply(%Filter{}, accumulator, _key, nil), do: accumulator
  def apply(%Filter{}, accumulator, key, value), do: Map.put(accumulator, key, value)

  @impl Box.DataFilter
  def to_query(%Filter{}, _key, nil), do: :ignore
  def to_query(%Filter{}, _key, value), do: value
end
