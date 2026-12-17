defmodule Box.PoolProcessor.QueueBehaviour do
  @type watcher :: pid()

  @type state :: any()

  @callback init(Keyword.t()) :: {:ok, state()} | {:load, state()}
  @callback load(state(), Keyword.t()) :: state()
  @callback enqueue(state(), Box.PoolProcessor.execute_function(), [watcher()]) :: state()
  @callback dequeue(state()) ::
              :empty | {Box.PoolProcessor.execute_function(), [watcher()], state()}

  @type queue_spec :: {module(), Keyword.t()}

  @doc "Initializes the queue state using the queue module's options"
  @spec init(queue_spec()) :: {:ok, state()} | {:load, state()}
  def init({module, options}) do
    module.init(options)
  end

  @doc "Loads the queue state using the queue module"
  @spec load(queue_spec(), state()) :: state()
  def load({module, options}, state) do
    module.load(state, options)
  end

  @doc "Enqueues a function with its watchers in the queue state"
  @spec enqueue(queue_spec(), state(), Box.PoolProcessor.execute_function(), [watcher()]) ::
          state()
  def enqueue({module, _}, state, mfa, watchers) do
    module.enqueue(state, mfa, watchers)
  end

  @doc "Dequeues the next function and its watchers from the queue state"
  @spec dequeue(queue_spec(), state()) ::
          :empty | {Box.PoolProcessor.execute_function(), [watcher()], state()}
  def dequeue({module, _}, state) do
    module.dequeue(state)
  end
end
