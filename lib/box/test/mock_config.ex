if Code.ensure_loaded?(ExUnit) do
  defmodule Box.Test.MockConfig do
    @doc "Merges the given options into the application config, restored on test exit"
    @spec mock_config(atom(), Keyword.t()) :: :ok
    def mock_config(root_key, opts) do
      root_key
      |> get_current_config()
      |> reset_on_test_exit()
      |> Config.__merge__([{root_key, opts}])
      |> put_config()
    end

    @doc "Merges the given options under a key of the application config, restored on test exit"
    @spec mock_config(atom(), atom(), Keyword.t()) :: :ok
    def mock_config(root_key, key, opts) do
      root_key
      |> get_current_config()
      |> reset_on_test_exit()
      |> Config.__merge__([{root_key, [{key, opts}]}])
      |> put_config()
    end

    defp get_current_config(root_key) do
      [{root_key, Application.get_all_env(root_key)}]
    end

    defp reset_on_test_exit([{root_key, _}] = config) do
      ExUnit.Callbacks.on_exit({Box.Test.MockConfig, root_key}, fn ->
        Application.put_all_env(config)
      end)

      config
    end

    defp put_config(config) do
      Application.put_all_env(config)
    end
  end
end
