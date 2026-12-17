if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase.Middleware.Logger do
    use Box.UseCase.Middleware
  end
end
