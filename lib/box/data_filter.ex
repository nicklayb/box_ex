defmodule Box.DataFilter do
  @type accumulator() :: any()

  @type filter() :: struct()

  @type key() :: atom()

  @type params() :: map()

  @type query_key() :: atom() | String.t()

  @type query_params() :: %{optional(String.t()) => any()}

  @type query_option() :: {:accumulator, map()} | {:skip, [key()]}

  @callback cast(filter(), atom(), key()) :: struct() | filter()

  @callback apply(filter(), accumulator(), key(), any()) :: accumulator()

  @callback to_query(filter(), key(), any()) ::
              String.t() | nil | :ignore | {query_key(), String.t()}

  @doc "Defines a data filter struct with the given `:fields` and implements its helpers."
  @spec __using__(Keyword.t()) :: Macro.t()
  defmacro __using__(options) do
    quote do
      alias Box.DataFilter
      @behaviour Box.DataFilter

      @struct_fields unquote(options)
                     |> Keyword.fetch!(:fields)
                     |> Enum.map(fn {name, options} ->
                       {name, Keyword.get(options, :default)}
                     end)

      @fields Keyword.keys(@struct_fields)

      defstruct [{:__data_filter__, true} | @struct_fields]

      alias __MODULE__, as: Filter

      def fields, do: @fields

      def new, do: %__MODULE__{}

      def new(params) do
        DataFilter.cast_filter(new(), params)
      end

      def set(%__MODULE__{} = filter, key, value) do
        DataFilter.cast(filter, key, value)
      end

      def update(%__MODULE__{} = filter, params) do
        DataFilter.cast_filter(filter, params)
      end

      def apply_filter(query, %__MODULE__{} = filter) do
        DataFilter.apply_filter(query, filter)
      end

      def to_query_params(%__MODULE__{} = filter, options \\ []) do
        DataFilter.to_query_params(filter, options)
      end

      def to_query_string(%__MODULE__{} = filter, options \\ []) do
        DataFilter.to_query_string(filter, options)
      end

      def reduce_fields(%__MODULE__{} = filter, accumulator, function) do
        Enum.reduce(fields(), accumulator, fn key, acc ->
          function.({key, Map.fetch!(filter, key)}, acc)
        end)
      end
    end
  end

  @doc """
  Casts filter from a params set (can be either strings or atoms)

  ## Examples

      iex> filter = Box.DataFilter.cast_filter(Box.Support.CitizenFilter.new(), %{"name" => "Homer"})
      iex> {filter.name, filter.town}
      {"Homer", "Springfield"}
  """
  @spec cast_filter(filter(), params()) :: filter()
  def cast_filter(%filter_module{__data_filter__: true} = filter, params) do
    Enum.reduce(params, filter, fn {key, value}, acc ->
      case cast_key(filter_module, key) do
        nil ->
          acc

        key_atom ->
          cast(acc, key_atom, value)
      end
    end)
  end

  defp cast_key(_filter_module, key) when is_atom(key), do: key

  defp cast_key(filter_module, string_key) do
    Enum.find(filter_module.fields(), fn field_name ->
      to_string(field_name) == string_key
    end)
  end

  @doc """
  Casts filter from a key (can be either strings or atoms) and a value

  ## Examples

      iex> filter = Box.DataFilter.cast(Box.Support.CitizenFilter.new(), :town, "Shelbyville")
      iex> filter.town
      "Shelbyville"
  """
  @spec cast(filter(), key(), any()) :: filter()
  def cast(%filter_module{__data_filter__: true} = filter, key, raw_value) do
    case filter_module.cast(filter, key, raw_value) do
      %^filter_module{} = new_filter -> new_filter
      value -> Map.put(filter, key, value)
    end
  end

  @doc """
  Applies filter over accumulator

  ## Examples

      iex> filter = Box.Support.CitizenFilter.new(%{name: "Homer"})
      iex> Box.DataFilter.apply_filter(%{}, filter)
      %{name: "Homer", town: "Springfield"}
  """
  @spec apply_filter(accumulator(), filter()) :: accumulator()
  def apply_filter(query, %filter_module{__data_filter__: true} = filter) do
    filter_module.reduce_fields(filter, query, fn {field, value}, acc ->
      filter_module.apply(filter, acc, field, value)
    end)
  end

  @doc """
  Checks if a field is a valid one

  ## Examples

      iex> Box.DataFilter.valid_field?(Box.Support.CitizenFilter.new(), :town)
      true

      iex> Box.DataFilter.valid_field?(Box.Support.CitizenFilter.new(), :donut)
      false
  """
  @spec valid_field?(filter(), atom()) :: boolean
  def valid_field?(%filter_module{__data_filter__: true}, field),
    do: field in filter_module.fields()

  @doc """
  Converts a filter into a map of query parameters, skipping fields given in `:skip`.

  ## Examples

      iex> filter = Box.Support.CitizenFilter.new(%{name: "Homer"})
      iex> Box.DataFilter.to_query_params(filter, [])
      %{"name" => "Homer", "town" => "Springfield"}

      iex> filter = Box.Support.CitizenFilter.new(%{name: "Homer"})
      iex> Box.DataFilter.to_query_params(filter, skip: [:town])
      %{"name" => "Homer"}
  """
  @spec to_query_params(filter(), [query_option()]) :: query_params()
  def to_query_params(%filter_module{__data_filter__: true} = filter, options) do
    accumulator = Keyword.get(options, :accumulator, %{})
    skipped_fields = Keyword.get(options, :skip, [])

    filter_module.reduce_fields(filter, accumulator, fn {field, value}, acc ->
      if field in skipped_fields do
        acc
      else
        put_query_param(acc, filter, field, value)
      end
    end)
  end

  defp put_query_param(query_params, %filter_module{} = filter, field, value) do
    case filter_module.to_query(filter, field, value) do
      :ignore -> query_params
      {key, value} when is_atom(key) -> Map.put(query_params, to_string(key), value)
      {key, value} -> Map.put(query_params, key, value)
      value -> Map.put(query_params, to_string(field), value)
    end
  end

  @doc """
  Converts a filter into an encoded URL query string.

  ## Examples

      iex> filter = Box.Support.CitizenFilter.new(%{name: "Homer Simpson"})
      iex> Box.DataFilter.to_query_string(filter, [])
      "name=Homer+Simpson&town=Springfield"
  """
  @spec to_query_string(filter(), [query_option()]) :: String.t()
  def to_query_string(%_{__data_filter__: true} = filter, options) do
    filter
    |> to_query_params(options)
    |> URI.encode_query()
  end
end
