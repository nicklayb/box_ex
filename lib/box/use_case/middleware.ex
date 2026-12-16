if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase.Middleware do
    defstruct [:module, :name, :options]

    alias Box.UseCase.Context
    alias Box.UseCase.Middleware

    @type context :: Context.t()
    @type action_result() ::
            :continue | {:continue, context()} | {:halt, any()}
    @type options :: Keyword.t()
    @type transaction_result :: {:ok, any()} | any()

    @callback init(options()) :: {:ok, options()} | :ok

    @callback before_validate(context(), options()) :: action_result()

    @callback after_validate(context(), options()) :: action_result()

    @callback before_transaction(context(), options()) :: action_result()

    @callback after_transaction(context(), options()) :: :ok

    defmacro __using__(_) do
      quote do
        import Box.UseCase.Middleware
        alias Box.UseCase.Middleware
        @behaviour Box.UseCase.Middleware

        def new(options \\ []) do
          {name, options_without_name} = Keyword.pop(options, :name, __MODULE__)

          init_options = __MODULE__.init(options_without_name)

          %Middleware{name: name, module: __MODULE__, options: init_options}
        end

        @impl Middleware
        def init(_), do: :ok

        @impl Middleware
        def before_validate(_, _), do: :continue

        @impl Middleware
        def after_validate(_, _), do: :continue

        @impl Middleware
        def before_transaction(_, _), do: :continue

        @impl Middleware
        def after_transaction(_, _), do: :ok

        defoverridable before_validate: 2,
                       after_validate: 2,
                       before_transaction: 2,
                       after_transaction: 2
      end
    end

    @callbacks ~w(before_validate after_validate before_transaction after_transaction)a

    def invoke(%Middleware{module: module, options: options} = middleware, :init) do
      case module.init(options) do
        :ok -> middleware
        {:ok, options} -> %Middleware{middleware | options: options}
      end
    end

    def invoke(
          %Middleware{module: module} = middleware,
          context,
          step
        )
        when step in @callbacks do
      case apply(module, step, [context]) do
        {:halt, reason} -> {:halt, middleware, reason}
        {:continue, updated_context} -> {:continue, updated_context}
        :continue -> {:continue, context}
      end
    end
  end
end
