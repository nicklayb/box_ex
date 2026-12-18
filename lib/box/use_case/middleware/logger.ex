if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase.Middleware.Logger do
    use Box.UseCase.Middleware

    alias Box.UseCase.Context
    require Logger

    @impl Box.UseCase.Middleware
    def before_validate(context, options) do
      log(:before_validate, context, options)
      :continue
    end

    @impl Box.UseCase.Middleware
    def after_validate(context, options) do
      log(:after_validate, context, options)
      :continue
    end

    @impl Box.UseCase.Middleware
    def before_transaction(context, options) do
      log(:before_transaction, context, options)
      :continue
    end

    @impl Box.UseCase.Middleware
    def after_transaction(context, options) do
      log(:after_transaction, context, options)
      :continue
    end

    @default_levels %{
      before_validate: :debug,
      after_validate: :info,
      before_transaction: :debug,
      after_transaction: :info
    }
    defp log(step, context, options) do
      case Keyword.get_lazy(options, step, fn -> Map.fetch!(@default_levels, step) end) do
        :disabled ->
          :noop

        level ->
          message = build_message(step, context, options)
          Logger.log(level, message)
      end
    end

    defp build_message(step, %Context{use_case: use_case, params: params} = context, options) do
      format_params = Keyword.get(options, :format_params, &inspect/1)
      formatted_params = format_params.(params)
      metadata_extractor = Keyword.get(options, :extract_metadata, fn _ -> [] end)
      metadata = metadata_extractor.(context)

      "[UseCase.#{inspect(step)}] [#{inspect(use_case)}] [#{inspect(metadata)}] #{formatted_params}"
    end
  end
end
