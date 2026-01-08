defmodule Searex.Autocomplete.GoogleTest do
  use SearexCase, async: false

  alias Searex.Autocomplete.Google

  describe "suggest/3" do
    test "returns suggestions for query" do
      with_cassette "autocomplete_google_elixir" do
        {:ok, suggestions} = Google.suggest("elixir", "en", 5000)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "handles different locale" do
      with_cassette "autocomplete_google_elixir_de" do
        {:ok, suggestions} = Google.suggest("elixir", "de-DE", 5000)
        assert is_list(suggestions)
      end
    end

    test "strips HTML from suggestions" do
      with_cassette "autocomplete_google_test_html" do
        {:ok, suggestions} = Google.suggest("test", "en", 5000)
        assert is_list(suggestions)
        # Ensure no HTML tags remain in suggestions
        for suggestion <- suggestions do
          refute suggestion =~ ~r/<[^>]+>/
        end
      end
    end

    test "handles empty response" do
      with_cassette "autocomplete_google_empty" do
        {:ok, suggestions} = Google.suggest("xyznonexistent123", "en", 5000)
        assert is_list(suggestions)
      end
    end
  end
end
