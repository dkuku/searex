defmodule Searex.Autocomplete.QwantTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.Qwant

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_qwant_elixir" do
        {:ok, suggestions} = Qwant.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles different locale" do
      with_cassette "autocomplete_qwant_elixir_de" do
        {:ok, suggestions} = Qwant.suggest("elixir", "de-DE", 5000)
        assert is_list(suggestions)
      end
    end

    test "handles empty response" do
      with_cassette "autocomplete_qwant_empty" do
        {:ok, suggestions} = Qwant.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
