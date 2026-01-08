defmodule Searex.Autocomplete.StartpageTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.Startpage

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_startpage_elixir" do
        {:ok, suggestions} = Startpage.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles different locale" do
      with_cassette "autocomplete_startpage_elixir_de" do
        {:ok, suggestions} = Startpage.suggest("elixir", "de-DE", 5000)
        assert is_list(suggestions)
      end
    end

    test "handles empty response" do
      with_cassette "autocomplete_startpage_empty" do
        {:ok, suggestions} = Startpage.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
