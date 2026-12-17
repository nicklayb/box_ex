if Code.ensure_loaded?(Ecto.Multi) do
  defmodule Box.UseCase do
    @moduledoc """
    Use cases are a way to perform mutation in the system through
    automatic transactioning. They can perform validation and side
    effects when the results is a success one.

    ## Examples

    The following use case is one that handles User creation from an admin panel.

    1. It expects an optiona `authenticated_user` to make sure that only admin users
    can actually create users
    2. It's gonna run the insertion in a transaction, if validation succeeded
    3. It's gonna broadcast a pub sub message (maybe to update a table in live) and
    send an email to the user, if the transaction succeeded
    4. Finally an `{:ok, user}` will be returned from this execution rather than the multi result.

    ```elixir
    defmodule Accounts.CreateUser do
      use Box.UseCase

      @impl Box.UseCase
      def validate(params, [authenticated_user: %User{role: "admin"}]) do
        {:ok, params}
      end

      def validate(_, _), do: {:error, :insufficient_permissions}

      @impl Box.UseCase
      def run(multi, params, _options) do
        Ecto.Multi.insert(:user, User.changeset(params))
      end

      @impl Box.UseCase
      def after_run(%{user: %User{id: user_id, email: email}}) do
        PubSub.broadcast("users", {:new_user, user_id})
        Mailer.send_welcome_email(email)
      end

      @impl Box.UseCase
      def return(%{user: %User{} = user}) do
        {:ok, user}
      end
    end
    ```
    """
    alias Box.UseCase.Context

    @doc """
    Validates if a given use case can be run or not. This can receive options so you can ensure a user's
    presence, some sort of roles etc... If it returns an ̀`{:ok, _}` tuple, we'll move forward to the
    `run/3` callback in order to build an ecto multi.
    """
    @callback validate(Context.params(), Keyword.t()) ::
                {:ok, Context.params()} | :ignore | {:error, any()}

    @doc """
    This is where the actual transaction body happens. This receives an empty multi for the use
    to add new transaction step to it. It also receives the same options as the `validate/2` callback.
    """
    @callback run(Context.multi(), Context.params(), Keyword.t()) :: Context.multi()

    @doc """
    This callback will run some side effects post-transactions. It receives the Ecto.Multi result
    as-is so a use can can do various thing from the step. Maybe broadcast a message to a post topic
    when a new comment is created or send an email to a newly created user. Return value is ignored.
    """
    @callback after_run(Context.params(), Keyword.t()) :: any()

    @doc """
    This callback is involved right before returning. We'll use this callback to "simplify" the return
    value. This can be used to return only a main entity from a 5-6 steps multi result and even preload
    some relations.
    """
    @callback return(Context.params(), Keyword.t()) :: any()

    @doc "Implements the `Box.UseCase` behaviour with default `validate/2`, `after_run/2` and `return/2`"
    @spec __using__(Keyword.t()) :: Macro.t()
    defmacro __using__(_) do
      quote do
        @behaviour Box.UseCase

        def validate(map, _), do: {:ok, map}

        def after_run(_map, _), do: :ok

        def return(map, _), do: map

        defoverridable(validate: 2, after_run: 2, return: 2)
      end
    end

    @doc "Executes a use case"
    @spec execute(Context.use_case(), Context.params(), [Context.input_option()]) ::
            {:ok, any()} | :ignore | {:error, any()}
    def execute(module, params, input_options) do
      context =
        Context.init(module, params, input_options)

      with {:ok, valid_context} <- Context.validate(context),
           {:ok, built_context} <- Context.build_multi(valid_context),
           {:ok, ran_context} <- Context.run(built_context) do
        Context.post_run(ran_context)
      end
    end

    @doc "Executes a use case, raising if it fails"
    @spec execute!(Context.use_case(), Context.params(), [Context.input_option()]) :: any()
    def execute!(module, params, options) do
      case execute(module, params, options) do
        {:ok, result} ->
          result

        :ignore ->
          :ignore

        {:error, _} = error ->
          raise "Usecase #{module} execution failed with #{inspect(error)}"

        {:error, _, _} = error ->
          raise "Usecase #{module} execution failed with #{inspect(error)}"
      end
    end
  end
end
