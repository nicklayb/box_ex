if Code.ensure_loaded?(Ecto.Changeset) and Code.ensure_loaded?(Gettext) do
  defmodule Box.Ecto.Changeset do
    @moduledoc """
    Ecto changeset helper functions.
    """
    import Ecto.Changeset

    require Ecto.Query

    @type touch_timestamp_option :: {:key, atom()} | {:setter, atom()} | {:only_once?, boolean()}

    @doc """
    Updates a schema's timestamp from a boolean field. The schema
    needs to have a virtual field to check if it should update the
    timestamp or not.

    By default, the function infers the timestamp field's name from
    the virtual field's name.

    ## Example

    Calling `touch_timestamp(changeset, setter: :inverted)` will
    attempt to update the `inverted_at` timestamp. This can be
    overriden with thie `:key` option
    """
    @spec touch_timestamp(Ecto.Changeset.t(), [touch_timestamp_option()]) :: Ecto.Changeset.t()
    def touch_timestamp(%Ecto.Changeset{} = changeset, options) do
      Box.Ecto.Changeset.update_valid(changeset, fn changeset ->
        setter = Keyword.fetch!(options, :setter)
        key = Keyword.get_lazy(options, :key, fn -> String.to_existing_atom("#{setter}_at") end)
        only_once? = Keyword.get(options, :only_once?, false)
        touch? = get_change(changeset, setter)
        timestamp = DateTime.truncate(DateTime.utc_now(), :second)

        case {touch?, only_once?} do
          {true, true} ->
            change_empty(changeset, key, timestamp)

          {true, false} ->
            put_change(changeset, key, timestamp)

          {false, _} ->
            put_change(changeset, key, nil)

          _ ->
            changeset
        end
      end)
    end

    @doc """
    Hashes a value using the given `:hash_function`, only if the changeset is valid

    ## Examples

        iex> changeset = Ecto.Changeset.cast({%{}, %{password: :string}}, %{password: "donuts"}, [:password])
        iex> changeset = Box.Ecto.Changeset.hash(changeset, :password, hash_function: &String.reverse/1)
        iex> changeset.changes
        %{password: "stunod"}
    """
    @spec hash(Ecto.Changeset.t(), atom()) :: Ecto.Changeset.t()
    def hash(%Ecto.Changeset{} = changeset, field, options \\ []) do
      hash_function = Keyword.fetch!(options, :hash_function)

      Box.Ecto.Changeset.update_valid(changeset, fn changeset ->
        update_change(changeset, field, hash_function)
      end)
    end

    @type format_error_option :: {:gettext, module()}
    @doc "Formats a changeset error"
    @spec format_error({atom(), {String.t(), Keyword.t()}} | {String.t(), Keyword.t()}, [
            format_error_option()
          ]) ::
            String.t()
    def format_error(error, options \\ [])

    def format_error({_field_name, {_message, _options} = error}, options),
      do: format_error(error, options)

    def format_error({message, options}, format_options) do
      gettext = Keyword.fetch!(format_options, :gettext)

      case Keyword.get(options, :count) do
        nil ->
          Gettext.dgettext(gettext, "errors", message, options)

        count ->
          Gettext.dngettext(gettext, "errors", message, message, count, options)
      end
    end

    @doc """
    Trims fields values in changeset

    ## Examples

        iex> changeset = Ecto.Changeset.cast({%{}, %{name: :string}}, %{name: "  Homer  "}, [:name])
        iex> Box.Ecto.Changeset.trim(changeset, :name).changes
        %{name: "Homer"}
    """
    @spec trim(Ecto.Changeset.t(), [atom()] | atom()) :: Ecto.Changeset.t()
    def trim(%Ecto.Changeset{} = changeset, field_or_fields) do
      field_or_fields
      |> List.wrap()
      |> Enum.reduce(changeset, fn field, changeset ->
        Ecto.Changeset.update_change(changeset, field, &String.trim/1)
      end)
    end

    @doc """
    Generates a unique value. Requires at least a generator and a length

    ## Examples

        generate_unique(changeset, :code, generator: Box.Generator.Base64, length: 12)

    The above generates a 12 char long base 64 encoded string as ̀`:code`
    """
    @spec generate_unique(Ecto.Changeset.t(), atom(), Keyword.t()) :: Ecto.Changeset.t()
    def generate_unique(%Ecto.Changeset{} = changeset, field, options) do
      {generator, options} = Keyword.pop!(options, :generator)
      value = Box.Generator.unique(generator, options)
      Ecto.Changeset.put_change(changeset, field, value)
    end

    @doc """
    Applies a given function a valid changeset, returns invalid changesets untouched

    ## Examples

        iex> changeset = Ecto.Changeset.change({%{}, %{name: :string}})
        iex> Box.Ecto.Changeset.update_valid(changeset, &Ecto.Changeset.put_change(&1, :name, "Homer")).changes
        %{name: "Homer"}

        iex> changeset = Ecto.Changeset.add_error(Ecto.Changeset.change({%{}, %{name: :string}}), :name, "is invalid")
        iex> Box.Ecto.Changeset.update_valid(changeset, &Ecto.Changeset.put_change(&1, :name, "Homer")).changes
        %{}
    """
    @spec update_valid(Ecto.Changeset.t(), (Ecto.Changeset.t() -> Ecto.Changeset.t())) ::
            Ecto.Changeset.t()
    def update_valid(%Ecto.Changeset{valid?: true} = changeset, function) do
      function.(changeset)
    end

    def update_valid(changeset, _), do: changeset

    @type slug_exists_function :: (String.t() -> boolean())

    @type generate_slug_option ::
            {:source, atom()}
            | {:field, atom()}
            | {:exists?, slug_exists_function()}
            | {:separator, String.t()}
    @doc """
    Generates a slug from another field on the schema

    ## Examples

        iex> types = %{name: :string, slug: :string}
        iex> changeset = Ecto.Changeset.cast({%{}, types}, %{name: "Moe's Tavern"}, [:name])
        iex> Box.Ecto.Changeset.generate_slug(changeset, source: :name, exists?: &(&1 == "moes-tavern")).changes
        %{name: "Moe's Tavern", slug: "moes-tavern-1"}
    """
    @spec generate_slug(Ecto.Changeset.t(), [generate_slug_option()]) :: Ecto.Changeset.t()
    def generate_slug(%Ecto.Changeset{} = changeset, options) do
      source_field = Keyword.fetch!(options, :source)
      destination_field = Keyword.get(options, :field, :slug)

      case Ecto.Changeset.get_change(changeset, source_field) do
        nil ->
          changeset

        name ->
          slug = generate_unique_slug(name, options)

          Ecto.Changeset.put_change(changeset, destination_field, slug)
      end
    end

    defp generate_unique_slug(name, options, incrementer \\ nil) do
      new_slug = Box.String.to_slug(name, Keyword.put(options, :incrementer, incrementer))
      exists? = Keyword.fetch!(options, :exists?)

      if exists?.(new_slug) do
        generate_unique_slug(name, options, next_incrementer(incrementer))
      else
        new_slug
      end
    end

    defp next_incrementer(nil), do: 1
    defp next_incrementer(integer), do: integer + 1

    @doc """
    Puts a default value change if no value is provided

    ## Examples

        iex> changeset = Ecto.Changeset.change({%{town: nil}, %{town: :string}})
        iex> Box.Ecto.Changeset.put_default_change(changeset, :town, "Springfield").changes
        %{town: "Springfield"}

        iex> changeset = Ecto.Changeset.change({%{town: nil}, %{town: :string}}, %{town: "Shelbyville"})
        iex> Box.Ecto.Changeset.put_default_change(changeset, :town, fn -> "Springfield" end).changes
        %{town: "Shelbyville"}
    """
    @spec put_default_change(Ecto.Changeset.t(), atom(), (-> any()) | any) ::
            Ecto.Changeset.t()
    def put_default_change(%Ecto.Changeset{} = changeset, field, value_or_function) do
      case Ecto.Changeset.get_field(changeset, field) do
        nil -> Ecto.Changeset.put_change(changeset, field, resolve_default(value_or_function))
        _current_value -> changeset
      end
    end

    defp resolve_default(function) when is_function(function, 0), do: function.()
    defp resolve_default(value), do: value

    @doc """
    Changes a field that is expected to be empty before, adding error if a value is already set

    ## Examples

        iex> changeset = Ecto.Changeset.change({%{name: nil}, %{name: :string}})
        iex> Box.Ecto.Changeset.change_empty(changeset, :name, "Homer").changes
        %{name: "Homer"}

        iex> changeset = Ecto.Changeset.change({%{name: "Marge"}, %{name: :string}})
        iex> Box.Ecto.Changeset.change_empty(changeset, :name, "Homer").errors
        [name: {"expected to be empty, got Marge", []}]
    """
    @spec change_empty(Ecto.Changeset.t(), atom(), any()) :: Ecto.Changeset.t()
    def change_empty(%Ecto.Changeset{} = changeset, field, value) do
      case get_field(changeset, field) do
        nil ->
          put_change(changeset, field, value)

        other ->
          add_error(changeset, field, "expected to be empty, got #{other}")
      end
    end
  end
end
