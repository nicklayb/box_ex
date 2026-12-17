defmodule Box.Keyword do
  @type key :: atom()

  @doc """
  Renames a key in a keyword list, if present.

  ## Examples

      iex> Box.Keyword.rename([name: "Homer", town: "Springfield"], :town, :city)
      [city: "Springfield", name: "Homer"]

      iex> Box.Keyword.rename([name: "Homer"], :town, :city)
      [name: "Homer"]
  """
  @spec rename(Keyword.t(), key(), key()) :: Keyword.t()
  def rename(keyword, from_key, to_key) do
    case Keyword.pop(keyword, from_key) do
      {nil, unchanged} -> unchanged
      {value, rest_keyword} -> Keyword.put(rest_keyword, to_key, value)
    end
  end

  @type pop_all_options ::
          {:optional, [{key(), any()}]} | {:required, [key()]}

  @doc """
  Pops optional (with defaults) and required keys from a keyword list into a map.

  ## Examples

      iex> Box.Keyword.pop_all([name: "Homer", job: "Safety inspector"], optional: [town: "Springfield"], required: [:name])
      {%{name: "Homer", town: "Springfield"}, [job: "Safety inspector"]}
  """
  @spec pop_all(Keyword.t(), [pop_all_options()]) :: {map(), Keyword.t()}
  def pop_all(keyword, options) do
    optional = Keyword.get(options, :optional, [])
    required = Keyword.get(options, :required, [])

    result =
      Enum.reduce(optional, {%{}, keyword}, fn {key, default}, {acc, current_keyword} ->
        {value, updated_keyword} = Keyword.pop(current_keyword, key, default)

        {Map.put(acc, key, value), updated_keyword}
      end)

    Enum.reduce(required, result, fn key, {acc, current_keyword} ->
      {value, updated_keyword} = Keyword.pop!(current_keyword, key)

      {Map.put(acc, key, value), updated_keyword}
    end)
  end
end
