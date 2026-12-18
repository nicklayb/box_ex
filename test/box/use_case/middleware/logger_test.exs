defmodule Box.UseCase.Middleware.LoggerTest do
  use Box.BaseCase

  import ExUnit.CaptureLog

  alias Box.UseCase.Context
  alias Box.UseCase.Middleware.Logger, as: LoggerMiddleware

  @moduletag :capture_log

  @params %{name: "Homer", town: "Springfield"}
  @formatted_params inspect(@params)

  @default_level_by_step %{
    before_validate: :debug,
    after_validate: :info,
    before_transaction: :debug,
    after_transaction: :info
  }

  defmodule KwikEMartUseCase do
    @moduledoc false
  end

  defp build_context do
    Context.init(KwikEMartUseCase, @params, run: fn multi, _params, _options -> multi end)
  end

  defp invoke(step, options) do
    apply(LoggerMiddleware, step, [build_context(), options])
  end

  defp expected_message(step, metadata, formatted_params) do
    "[UseCase.#{inspect(step)}] [#{inspect(KwikEMartUseCase)}] [#{inspect(metadata)}] #{formatted_params}"
  end

  for {step, default_level} <- @default_level_by_step do
    describe "#{step}/2" do
      test "returns :continue" do
        assert :continue == invoke(unquote(step), [])
      end

      test "logs at #{default_level} level by default" do
        {result, log} =
          with_log([level: :debug], fn -> invoke(unquote(step), []) end)

        assert :continue == result
        assert log =~ "[#{unquote(default_level)}]"
        assert log =~ expected_message(unquote(step), [], @formatted_params)
      end

      test "logs at a custom level given through options" do
        options = [{unquote(step), :warning}]

        log = capture_log([level: :debug], fn -> invoke(unquote(step), options) end)

        assert log =~ "[warning]"
        refute log =~ "[#{unquote(default_level)}]"
        assert log =~ expected_message(unquote(step), [], @formatted_params)
      end

      test "logs nothing when disabled" do
        options = [{unquote(step), :disabled}]

        {result, log} = with_log([level: :debug], fn -> invoke(unquote(step), options) end)

        assert :continue == result
        assert "" == log
      end

      test "logs with empty metadata when no :extract_metadata option is given" do
        log = capture_log([level: :debug], fn -> invoke(unquote(step), []) end)

        assert log =~ expected_message(unquote(step), [], @formatted_params)
      end
    end
  end

  describe "options" do
    test ":format_params formats the params in the message" do
      options = [format_params: fn %{name: name} -> "D'oh! #{name}" end]

      log = capture_log([level: :debug], fn -> invoke(:before_validate, options) end)

      assert log =~ expected_message(:before_validate, [], "D'oh! Homer")
    end

    test ":extract_metadata receives the context and its result is logged" do
      options = [
        extract_metadata: fn %Context{params: %{town: town}} -> [town: town, bar: "Moe's"] end
      ]

      log = capture_log([level: :debug], fn -> invoke(:after_transaction, options) end)

      expected_metadata = [town: "Springfield", bar: "Moe's"]
      assert log =~ expected_message(:after_transaction, expected_metadata, @formatted_params)
    end
  end
end
