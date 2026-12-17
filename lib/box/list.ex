defmodule Box.List do
  @moduledoc """
  Helper functions to work with List.
  """

  @doc """
  Returns true if the list as at least `count` elements, we
  are using list pattern match in order to make sure that whole
  list is not crawled.

  ## Examples

      iex> Box.List.at_least?(["Homer", "Marge", "Bart"], 2)
      true

      iex> Box.List.at_least?(["Maggie"], 2)
      false
  """
  @spec at_least?(list(), non_neg_integer()) :: boolean()
  def at_least?(list, count) do
    at_least?(list, count, 0)
  end

  defp at_least?(_, count, current) when current >= count, do: true
  defp at_least?([], _, _), do: false
  defp at_least?([_ | rest], count, current), do: at_least?(rest, count, current + 1)

  @doc """
  Appends value (or lazy value) if the condition evaluates to true.

  ## Examples

      iex> Box.List.append_if([:homer], :marge, true)
      [:homer, :marge]

      iex> Box.List.append_if([:homer], fn -> :marge end, fn -> false end)
      [:homer]
  """
  @spec append_if([], (-> any()) | any(), (-> boolean()) | boolean()) :: []
  def append_if(list \\ [], data_or_function, condition_or_function) do
    map_if(list, condition_or_function, fn list ->
      list ++ [maybe_evaluate(data_or_function)]
    end)
  end

  @doc """
  Prepends value (or lazy value) if the condition evaluates to true.

  ## Examples

      iex> Box.List.prepend_if([:marge], :homer, true)
      [:homer, :marge]

      iex> Box.List.prepend_if([:marge], fn -> :homer end, false)
      [:marge]
  """
  @spec prepend_if([], (-> any()) | any(), (-> boolean()) | boolean()) :: []
  def prepend_if(list \\ [], data_or_function, condition_or_function) do
    map_if(list, condition_or_function, fn list ->
      [maybe_evaluate(data_or_function) | list]
    end)
  end

  defp map_if(list, condition, mapper) do
    if maybe_evaluate(condition) do
      mapper.(list)
    else
      list
    end
  end

  defp maybe_evaluate(function) when is_function(function, 0) do
    function.()
  end

  defp maybe_evaluate(value), do: value
end
