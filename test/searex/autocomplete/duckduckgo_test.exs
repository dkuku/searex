defmodule Searex.Autocomplete.DuckDuckGoTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.DuckDuckGo

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_duckduckgo_elixir" do
        {:ok, suggestions} = DuckDuckGo.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles different locale" do
      with_cassette "autocomplete_duckduckgo_elixir_de" do
        {:ok, suggestions} = DuckDuckGo.suggest("elixir", "de-DE", 5000)
        assert is_list(suggestions)
      end
    end

    test "returns empty list on error" do
      with_cassette "autocomplete_duckduckgo_empty" do
        {:ok, suggestions} = DuckDuckGo.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
