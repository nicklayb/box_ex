defmodule Box.Map do
  @moduledoc """
  Extra functions to work with map. 

  Specifically, this include function to work with maps independent
  of the key type. These functions should be used everywhere we
  manipulate changeset params to ensure they both work with string
  and atom maps and support UI inputs as well as console input.
  """

  @doc """
  Gets first entry that matches in the map

  ## Examples

      iex> Box.Map.get_first(%{"nickname" => "Homie"}, [:name, :nickname])
      {:nickname, "Homie"}

      iex> Box.Map.get_first(%{town: "Springfield"}, [:name, :nickname])
      nil
  """
  @spec get_first(map(), [atom()]) :: {atom(), any()} | nil
  def get_first(map, keys) do
    Enum.find_value(keys, fn key ->
      case get(map, key) do
        nil -> false
        value -> {key, value}
      end
    end)
  end

  @doc """
  Puts a value in a map. The provided needs to be an atom
  though it'll automatically be converted to a string if the map is
  string keyed.

  ## Examples

      iex> Box.Map.put(%{"name" => "Homer"}, :town, "Springfield")
      %{"name" => "Homer", "town" => "Springfield"}

      iex> Box.Map.put(%{name: "Homer"}, :town, "Springfield")
      %{name: "Homer", town: "Springfield"}
  """
  @spec put(map(), atom(), any()) :: map()
  def put(map, key, value) do
    key = cast_key(map, key)
    Map.put(map, key, value)
  end

  @doc """
  Puts a new value in a map. The provided needs to be an atom
  though it'll automatically be converted to a string if the map is
  string keyed.

  ## Examples

      iex> Box.Map.put_new(%{"name" => "Homer"}, :name, "Bart")
      %{"name" => "Homer"}

      iex> Box.Map.put_new(%{name: "Homer"}, :town, "Springfield")
      %{name: "Homer", town: "Springfield"}
  """
  @spec put_new(map(), atom(), any()) :: map()
  def put_new(map, key, value) do
    key = cast_key(map, key)
    Map.put_new(map, key, value)
  end

  @doc """
  Puts a new lazy value in a map. The provided needs to be an atom
  though it'll automatically be converted to a string if the map is
  string keyed.

  ## Examples

      iex> Box.Map.put_new_lazy(%{"name" => "Homer"}, :town, fn -> "Springfield" end)
      %{"name" => "Homer", "town" => "Springfield"}
  """
  @spec put_new_lazy(map(), atom(), (-> any())) :: map()
  def put_new_lazy(map, key, value_function) do
    key = cast_key(map, key)
    Map.put_new_lazy(map, key, value_function)
  end

  @doc """
  Gets a value in a map from key. The provided needs to be an atom
  though it'll automatically be converted to a string if the map is
  string keyed.

  ## Examples

      iex> Box.Map.get(%{"name" => "Homer"}, :name)
      "Homer"

      iex> Box.Map.get(%{name: "Homer"}, :name)
      "Homer"
  """
  @spec get(map(), atom()) :: any()
  def get(map, key) do
    key = cast_key(map, key)
    Map.get(map, key)
  end

  defp cast_key(map, key) do
    case key(map) do
      :string -> to_string(key)
      :atom -> key
    end
  end

  @doc """
  Gets a value from a key in a map with a default value. Unlike
  Map.get/3, this function will return the default even if the key
  exists but the value is nil.

  ## Examples

      iex> Box.Map.get_with_default(%{name: nil}, :name, "Homer")
      "Homer"

      iex> Box.Map.get_with_default(%{name: "Bart"}, :name, "Homer")
      "Bart"
  """
  @spec get_with_default(map(), any(), any()) :: any()
  def get_with_default(map, key, default) do
    case Map.get(map, key) do
      nil -> default
      value -> value
    end
  end

  defp key(map) do
    case Map.keys(map) do
      [binary | _] when is_binary(binary) -> :string
      _ -> :atom
    end
  end

  @doc """
  Maps map values within the same key

  ## Examples

      iex> Box.Map.map_values(%{homer: 39, bart: 10}, fn {_key, age} -> age + 1 end)
      %{bart: 11, homer: 40}
  """
  @spec map_values(map(), (any(), any() -> any())) :: map()
  def map_values(map, function) do
    Enum.reduce(map, %{}, fn {key, value}, acc ->
      updated_value = function.({key, value})
      Map.put(acc, key, updated_value)
    end)
  end

  @doc """
  Updates a map value from its key only if it exists

  ## Examples

      iex> Box.Map.update_if_exists(%{bart: 10}, :bart, &(&1 + 1))
      %{bart: 11}

      iex> Box.Map.update_if_exists(%{bart: 10}, :lisa, &(&1 + 1))
      %{bart: 10}
  """
  @spec update_if_exists(map(), any(), (any() -> any())) :: map()
  def update_if_exists(map, key, function) do
    if Map.has_key?(map, key) do
      Map.update!(map, key, function)
    else
      map
    end
  end

  @doc """
  Takes only the given keys no matter the key type

  ## Examples

      iex> Box.Map.take(%{"name" => "Homer", "job" => "Safety inspector"}, [:name])
      %{name: "Homer"}
  """
  @spec take(map(), [atom()]) :: map()
  def take(map, keys) do
    Enum.reduce(keys, %{}, fn key, acc ->
      value = get(map, key)
      Map.put(acc, key, value)
    end)
  end

  @doc """
  Renames a key

  ## Examples

      iex> Box.Map.rename(%{town: "Springfield"}, :town, :city)
      %{city: "Springfield"}

      iex> Box.Map.rename(%{}, :town, :city, "Shelbyville")
      %{city: "Shelbyville"}
  """
  @spec rename(map(), any(), any(), any()) :: map()
  def rename(map, from, to, default \\ nil) do
    {value, map} = Map.pop(map, from, default)
    Map.put(map, to, value)
  end

  @doc """
  Filters map keeping the map structure

  ## Examples

      iex> Box.Map.filter(%{homer: 39, bart: 10, lisa: 8}, fn {_name, age} -> age < 18 end)
      %{bart: 10, lisa: 8}

      iex> Box.Map.filter(%{homer: 39, bart: 10}, %{maggie: 1}, fn {_name, age} -> age < 18 end)
      %{bart: 10, maggie: 1}
  """
  @spec filter(map(), map(), ({any(), any()} -> boolean())) :: map()
  def filter(map, initial_map \\ %{}, function) do
    Enum.reduce(map, initial_map, fn {key, value} = entry, acc ->
      if function.(entry) do
        Map.put(acc, key, value)
      else
        acc
      end
    end)
  end

  @doc """
  Fetches a key from a map returning a custom error if not found

  ## Examples

      iex> Box.Map.fetch(%{name: "Homer"}, :name, :not_found)
      {:ok, "Homer"}

      iex> Box.Map.fetch(%{name: "Homer"}, :town, :not_found)
      {:error, :not_found}
  """
  @spec fetch(map(), any(), any()) :: {:ok, any()} | {:error, any()}
  def fetch(map, key, error) do
    with :error <- Map.fetch(map, key) do
      {:error, error}
    end
  end
end
