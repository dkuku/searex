defmodule Searex.Autocomplete.BraveTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.Brave

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_brave_elixir" do
        {:ok, suggestions} = Brave.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles empty response" do
      with_cassette "autocomplete_brave_empty" do
        {:ok, suggestions} = Brave.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
