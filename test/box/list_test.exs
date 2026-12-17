defmodule Box.ListTest do
  use Box.BaseCase
  doctest Box.List

  describe "at_least?/2" do
    test "true if list as at least x elements" do
      assert Box.List.at_least?([], 0)
      refute Box.List.at_least?([], 3)
      refute Box.List.at_least?([1], 3)
      refute Box.List.at_least?([1, 2], 3)
      assert Box.List.at_least?([1, 2, 3], 3)
      assert Box.List.at_least?([1, 2, 3, 4], 3)
      assert Box.List.at_least?([1, 2, 3, 4, 5], 3)
    end
  end

  describe "append_if/3" do
    test "appends if condition is true" do
      assert [:a, :b] == Box.List.append_if([:a], :b, true)
      assert [:a] == Box.List.append_if([:a], :b, false)
      assert [:a, :b] == Box.List.append_if([:a], fn -> :b end, true)
      assert [:a] == Box.List.append_if([:a], fn -> :b end, false)
      assert [:a, :b] == Box.List.append_if([:a], fn -> :b end, fn -> true end)
      assert [:a] == Box.List.append_if([:a], fn -> :b end, fn -> false end)
      assert [:a, :b] == Box.List.append_if([:a], :b, fn -> true end)
      assert [:a] == Box.List.append_if([:a], :b, fn -> false end)

      assert [] == Box.List.append_if(:b, false)
      assert [:b] == Box.List.append_if(:b, true)
    end
  end

  describe "prepend_if/3" do
    test "prepends if condition is true" do
      assert [:b, :a] == Box.List.prepend_if([:a], :b, true)
      assert [:a] == Box.List.prepend_if([:a], :b, false)
      assert [:b, :a] == Box.List.prepend_if([:a], fn -> :b end, true)
      assert [:a] == Box.List.prepend_if([:a], fn -> :b end, false)
      assert [:b, :a] == Box.List.prepend_if([:a], fn -> :b end, fn -> true end)
      assert [:a] == Box.List.prepend_if([:a], fn -> :b end, fn -> false end)
      assert [:b, :a] == Box.List.prepend_if([:a], :b, fn -> true end)
      assert [:a] == Box.List.prepend_if([:a], :b, fn -> false end)

      assert [] == Box.List.prepend_if(:b, false)
      assert [:b] == Box.List.prepend_if(:b, true)
    end
  end
end
