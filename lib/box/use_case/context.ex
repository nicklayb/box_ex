if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase.Context do
    defstruct [
      :use_case,
      :params,
      :run_function,
      :use_case_options,
      :middlewares,
      :transaction_options,
      multi: Ecto.Multi.new(),
      result: :not_run_yet,
      assigns: %{}
    ]

    alias Box.UseCase.Context
    alias Box.UseCase.Middleware

    @type run_function :: (Ecto.Multi.t(), Keyword.t() ->
                             {:ok, any()} | {:error, any()} | {:error, any(), any(), any()})

    @type params :: any()

    @type multi :: Ecto.Multi.t()

    @type input_option ::
            {:transaction, Keyword.t()}
            | {:run, run_function()}
            | {:after_run?, boolean()}

    @type t :: %Context{
            use_case: module(),
            params: params(),
            run_function: run_function(),
            use_case_options: Keyword.t(),
            middlewares: [Middleware.t()],
            transaction_options: Keyword.t(),
            multi: multi(),
            result: :not_run_yet | term(),
            assigns: map()
          }

    def init(use_case, params, input_options) do
      {%{
         transaction: transaction_options,
         middlewares: middlewares,
         run: run_function
       },
       options} =
        Box.Keyword.pop_all(input_options,
          optional: [transaction: [], middlewares: []],
          required: [:run]
        )

      %Context{
        use_case: use_case,
        use_case_options: options,
        params: params,
        multi: Ecto.Multi.new(),
        result: :not_run_yet,
        transaction_options: transaction_options,
        run_function: run_function,
        middlewares: middlewares
      }
    end

    def validate(%Context{} = context) do
      with {:continue, %Context{} = new_context} <- invoke_middlewares(context, :before_validate),
           {:ok, %Context{} = validated_context} <- run_validation(new_context),
           {:continue, %Context{} = final_context} <-
             invoke_middlewares(validated_context, :after_validate) do
        {:ok, final_context}
      end
    end

    defp run_validation(
           %Context{
             use_case: use_case,
             use_case_options: use_case_options,
             params: params
           } = context
         ) do
      with {:ok, new_params} <- use_case.validate(params, use_case_options) do
        {:ok, %Context{context | params: new_params}}
      end
    end

    def build_multi(
          %Context{
            use_case: use_case,
            use_case_options: use_case_options,
            multi: multi,
            params: params
          } = context
        ) do
      case use_case.run(multi, params, use_case_options) do
        %Ecto.Multi{} = updated_multi ->
          {:ok, %Context{context | multi: updated_multi}}

        other ->
          raise "Expected UseCase #{inspect(use_case)} to return Ecto.Multi.t(), got: #{inspect(other)}"
      end
    end

    def run(%Context{} = context) do
      with {:continue, %Context{} = new_context} <-
             invoke_middlewares(context, :before_transaction),
           {:ok, %Context{} = ran_context} <- run_use_case(new_context) do
        invoke_middlewares(ran_context, :after_transaction)
        {:ok, ran_context}
      end
    end

    defp run_use_case(
           %Context{
             run_function: run_function,
             transaction_options: transaction_options,
             multi: multi
           } = context
         ) do
      with {:ok, result} <- run_function.(multi, transaction_options) do
        {:ok, %Context{context | result: result}}
      end
    end

    def post_run(%Context{
          use_case: use_case,
          use_case_options: use_case_options,
          params: params,
          result: result
        }) do
      options = Keyword.put(use_case_options, :params, params)

      if Keyword.get(options, :after_run?, true) do
        use_case.after_run(result, options)
      end

      {:ok, use_case.return(result, options)}
    end

    defp invoke_middlewares(%Context{middlewares: middlewares} = context, action) do
      invoke_middlewares(context, middlewares, action)
    end

    defp invoke_middlewares(%Context{} = context, [], _action) do
      {:continue, context}
    end

    defp invoke_middlewares(
           %Context{} = context,
           [%Middleware{} = middleware | middlewares],
           step
         ) do
      case Middleware.invoke(middleware, context, step) do
        {:continue, new_context} ->
          invoke_middlewares(new_context, middlewares, step)

        {:halt, middleware, reason} ->
          {:error, {:halted, middleware, reason}}
      end
    end

    def assign(%Context{} = context, key, value) do
      assign(context, fn assigns -> Map.put(assigns, key, value) end)
    end

    def assign(%Context{assigns: old_assigns} = context, function) do
      assigns = function.(old_assigns)
      %Context{context | assigns: assigns}
    end
  end
end
