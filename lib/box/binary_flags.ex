defmodule Box.BinaryFlags do
  @moduledoc """
  Stores flags under binary list.

  ## Example

  Suppose you have the following flags:

  - is admin
  - can log in
  - likes purple

  To persist that in a data structure, you will need _complex_ data structure such
  as lists or maps. Using binary flags, it can be stored under one integer.

  We'll map the flags above as various bits in the sequence, leftmost bit being "is admin"
  and rightmost being "likes purple" (as we'll wanna pad from left for new flags);

  - If the database has `2` as value, this becomes `010` in binary which means that only `can log in` is true.
  - The value 0 would mean all is false and 7 would mean all is true.
  """
  import Bitwise

  @type flag :: atom()
  @type flags :: [flag()]
  @type raw :: non_neg_integer()

  @doc """
  Casts a series of flags to an integer value

  ## Examples

      iex> Box.BinaryFlags.to_integer([:admin, :can_log_in, :likes_purple], [:admin, :likes_purple])
      5
  """
  @spec to_integer(flags(), flags()) :: raw()
  def to_integer(available_flags, flags) when is_list(flags) do
    available_flags
    |> Enum.reverse()
    |> Enum.reduce(0, fn flag, acc ->
      new_acc = acc <<< 1

      if flag in flags do
        new_acc + 1
      else
        new_acc
      end
    end)
  end

  @doc """
  Casts an integer to a series of flags

  ## Examples

      iex> Box.BinaryFlags.to_flags([:admin, :can_log_in, :likes_purple], 5)
      [:likes_purple, :admin]

      iex> Box.BinaryFlags.to_flags([:admin, :can_log_in], [:admin, :eats_donuts])
      [:admin]
  """
  @spec to_flags(flags(), flags() | raw()) :: flags()
  def to_flags(available_flags, list) when is_list(list) do
    Enum.reject(list, &(&1 not in available_flags))
  end

  def to_flags(available_flags, integer)
      when is_integer(integer) and integer >= 0 do
    {flags, _} =
      Enum.reduce(available_flags, {[], 1}, fn flag, {acc, current_binary} ->
        new_binary = current_binary <<< 1

        if Bitwise.band(integer, current_binary) > 0 do
          {[flag | acc], new_binary}
        else
          {acc, new_binary}
        end
      end)

    flags
  end
end
