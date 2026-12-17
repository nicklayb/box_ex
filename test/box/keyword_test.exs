defmodule Box.KeywordTest do
  use Box.BaseCase
  doctest Box.Keyword

  describe "rename/3" do
    test "renames key in a keyword list if present" do
      assert [new: 1] == Box.Keyword.rename([old: 1], :old, :new)
      assert [old: 1] == Box.Keyword.rename([old: 1], :dragon, :monster)
    end
  end

  describe "pop_all/2" do
    test "pops all keys into a map with defaults" do
      assert {%{a: 1, b: 20}, [c: 3]} =
               Box.Keyword.pop_all([a: 1, c: 3], optional: [b: 20], required: [:a])

      assert_raise(KeyError, fn -> Box.Keyword.pop_all([a: 1], required: [:b]) end)
    end
  end
end
