if Code.ensure_loaded?(Ecto.ParameterizedType) do
  defmodule Box.BinaryFlags.EctoType do
    @moduledoc """
    Binary flags type for integer (binary based) flag list.

    New flags *must* but added to the bottom of the list and not in between.
    """
    use Ecto.ParameterizedType

    alias Box.BinaryFlags

    @type parameters :: %{flags: [atom()]}

    @doc "Returns the underlying database type, an integer."
    @spec type(parameters()) :: :integer
    @impl Ecto.ParameterizedType
    def type(_), do: :integer

    @doc "Initializes the type parameters from the field's `:flags` option."
    @spec init(Keyword.t()) :: parameters()
    @impl Ecto.ParameterizedType
    def init(options) do
      %{flags: Keyword.fetch!(options, :flags)}
    end

    @doc """
    Casts an integer or a flag list into a flag list.

    ## Examples

        iex> Box.BinaryFlags.EctoType.cast(5, %{flags: [:bald, :lazy, :hungry]})
        {:ok, [:hungry, :bald]}

        iex> Box.BinaryFlags.EctoType.cast("Homer", %{flags: [:bald, :lazy, :hungry]})
        :error
    """
    @spec cast(integer() | [atom()] | any(), parameters()) :: {:ok, [atom()]} | :error
    @impl Ecto.ParameterizedType
    def cast(integer, %{flags: available_flags}) when is_integer(integer) do
      {:ok, BinaryFlags.to_flags(available_flags, integer)}
    end

    def cast(flags, %{flags: available_flags}) when is_list(flags) do
      {:ok, BinaryFlags.to_flags(available_flags, flags)}
    end

    def cast(_, _), do: :error

    @doc """
    Loads the database integer into a flag list.

    ## Examples

        iex> Box.BinaryFlags.EctoType.load(3, nil, %{flags: [:bald, :lazy, :hungry]})
        {:ok, [:lazy, :bald]}
    """
    @spec load(integer(), function(), parameters()) :: {:ok, [atom()]}
    @impl Ecto.ParameterizedType
    def load(integer, _, %{flags: available_flags}) when is_integer(integer) do
      {:ok, BinaryFlags.to_flags(available_flags, integer)}
    end

    @doc """
    Dumps a flag list into its database integer.

    ## Examples

        iex> Box.BinaryFlags.EctoType.dump([:lazy, :hungry], nil, %{flags: [:bald, :lazy, :hungry]})
        {:ok, 6}
    """
    @spec dump([atom()] | any(), function(), parameters()) :: {:ok, integer()} | :error
    @impl Ecto.ParameterizedType
    def dump(flags, _, %{flags: available_flags}) when is_list(flags) do
      {:ok, BinaryFlags.to_integer(available_flags, flags)}
    end

    def dump(_, _, _), do: :error
  end
end
