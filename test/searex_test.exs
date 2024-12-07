defmodule SearexTest do
  use ExUnit.Case
  doctest Searex

  test "evaluates numeric expressions" do
    data =
      [
        %{query: "1 + 1", result: "2"},
        %{query: "1 - 1", result: "0"},
        %{query: "1 * 1", result: "1"},
        %{query: "1 / 1", result: "1.0"}
        # %{query: "1.0 + 1.0", result: "2"},
        # %{query: "1.0 - 1.0", result: "0"},
        # %{query: "1.0 * 1.0", result: "1"},
        # %{query: "1.0 / 1.0", result: "1"},
        # %{query: "1.0 ** 1.0", result: "1"},
        # %{query: "1.0 ^ 1.0", result: "1"},
        # %{query: "1.000,0 + 1.000,0", result: "2.000"}
        # %{query: "1,0 + 1,0", result: "2"},
        # %{query: "1,0 - 1,0", result: "0"},
        # %{query: "1,0 * 1,0", result: "1"},
        # %{query: "1,0 / 1,0", result: "1.0"},
        # %{query: "1,0 ** 1,0", result: "1"},
        # %{query: "1,0 ^ 1,0", result: "1"},
        # %{query: "1 ** 1", result: "1"},
        # %{query: "1 ^ 1", result: "1"},
        # %{query: "1,000.0 + 1,000.0", result: "2,000"},
      ]

    Enum.map(data, fn x -> assert(Searex.eval(x.query) == x.result, x.query) end)
  end
end
