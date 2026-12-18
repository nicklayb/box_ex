if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase.Middleware do
    @moduledoc """
    Middlewares are hooks into various use case steps to alter
    or customize how a use case behaves.
    """
    defstruct [:module, :name, :options]

    alias Box.UseCase.Context
    alias Box.UseCase.Middleware

    @type context :: Context.t()
    @type action_result() ::
            :continue | {:continue, context()} | {:halt, any()}
    @type options :: Keyword.t() | map()
    @type transaction_result :: {:ok, any()} | any()
    @type step :: :before_validate | :after_validate | :before_transaction | :after_transaction

    @type t :: %Middleware{
            module: module(),
            name: atom(),
            options: options()
          }

    @doc "Inits the middleware. Returned options are passed as second arguments otherwise it's the raw options"
    @callback init(options()) :: {:ok, options()} | :ok

    @doc "Runs before the validation occurs"
    @callback before_validate(context(), options()) :: action_result()

    @doc "Runs after the validation occurs"
    @callback after_validate(context(), options()) :: action_result()

    @doc "Runs before the transaction runs"
    @callback before_transaction(context(), options()) :: action_result()

    @doc "Runs after the transaction runs"
    @callback after_transaction(context(), options()) :: action_result()

    @doc "Implements the `Box.UseCase.Middleware` behaviour with pass-through defaults and a `new/1` constructor"
    @spec __using__(Keyword.t()) :: Macro.t()
    defmacro __using__(_) do
      quote do
        import Box.UseCase.Middleware
        alias Box.UseCase.Middleware
        @behaviour Box.UseCase.Middleware

        def new(options \\ []) do
          Middleware.new(__MODULE__, options)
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
        def after_transaction(_, _), do: :continue

        defoverridable init: 1,
                       before_validate: 2,
                       after_validate: 2,
                       before_transaction: 2,
                       after_transaction: 2
      end
    end

    @callbacks ~w(before_validate after_validate before_transaction after_transaction)a

    @doc "Initializes the middleware"
    @spec new(module(), options()) :: t()
    def new(module, options \\ []) do
      {name, options_without_name} = Keyword.pop(options, :name, module)

      init_options =
        case module.init(options_without_name) do
          :ok -> options_without_name
          {:ok, updated_options} -> updated_options
        end

      %Middleware{name: name, module: module, options: init_options}
    end

    @doc "Invokes the middleware's `init/1` callback, or the callback matching the given step with the context"
    @spec invoke(t(), :init) :: t()
    def invoke(%Middleware{module: module, options: options} = middleware, :init) do
      case module.init(options) do
        :ok -> middleware
        {:ok, options} -> %Middleware{middleware | options: options}
      end
    end

    @spec invoke(t(), Context.t(), step()) ::
            {:continue, Context.t()} | {:halt, t(), any()}
    def invoke(
          %Middleware{module: module, options: options} = middleware,
          context,
          step
        )
        when step in @callbacks do
      case apply(module, step, [context, options]) do
        {:halt, reason} -> {:halt, middleware, reason}
        {:continue, updated_context} -> {:continue, updated_context}
        :continue -> {:continue, context}
      end
    end
  end
end
