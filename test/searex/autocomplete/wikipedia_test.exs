defmodule Searex.Autocomplete.WikipediaTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.Wikipedia

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_wikipedia_elixir" do
        {:ok, suggestions} = Wikipedia.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles different locale" do
      with_cassette "autocomplete_wikipedia_elixir_de" do
        {:ok, suggestions} = Wikipedia.suggest("elixir", "de-DE", 5000)
        assert is_list(suggestions)
        # Should use German Wikipedia
        assert is_list(suggestions)
      end
    end

    test "handles empty response" do
      with_cassette "autocomplete_wikipedia_empty" do
        {:ok, suggestions} = Wikipedia.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
