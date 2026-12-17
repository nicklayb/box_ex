if Code.ensure_loaded?(Ecto.Schema) do
  defmodule Box.Ecto.Schema do
    @doc "Defines a virtual boolean field and its matching `_at` datetime field."
    @spec flag(atom() | String.t(), Keyword.t()) :: Macro.t()
    defmacro flag(setter, options \\ []) do
      quote do
        # credo:disable-for-lines:3
        field(:"#{unquote(setter)}", :boolean, virtual: true)
        setter_field = Keyword.get(unquote(options), :key, "#{unquote(setter)}_at")
        field(:"#{setter_field}", :utc_datetime)
      end
    end
  end
end
