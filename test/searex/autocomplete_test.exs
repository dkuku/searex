defmodule Searex.AutocompleteTest do
  use SearexCase, async: false

  alias Searex.Autocomplete

  describe "backends/0" do
    test "returns list of available backends" do
      backends = Autocomplete.backends()
      assert is_list(backends)
      assert :google in backends
      assert :duckduckgo in backends
      assert :wikipedia in backends
      assert :brave in backends
      assert :qwant in backends
      assert :startpage in backends
    end
  end

  describe "suggest/2" do
    test "returns suggestions from default backend (duckduckgo)" do
      with_cassette "autocomplete_duckduckgo_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir")
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "returns suggestions with custom locale" do
      with_cassette "autocomplete_duckduckgo_elixir_locale" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", locale: "de")
        assert is_list(suggestions)
      end
    end

    test "returns suggestions from google backend" do
      with_cassette "autocomplete_google_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", backend: :google)
        assert is_list(suggestions)
        assert suggestions != []
      end
    end

    test "returns suggestions from wikipedia backend" do
      with_cassette "autocomplete_wikipedia_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", backend: :wikipedia)
        assert is_list(suggestions)
      end
    end

    test "returns suggestions from brave backend" do
      with_cassette "autocomplete_brave_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", backend: :brave)
        assert is_list(suggestions)
      end
    end

    test "returns suggestions from qwant backend" do
      with_cassette "autocomplete_qwant_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", backend: :qwant)
        assert is_list(suggestions)
      end
    end

    test "returns suggestions from startpage backend" do
      with_cassette "autocomplete_startpage_elixir" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", backend: :startpage)
        assert is_list(suggestions)
      end
    end

    test "returns empty list for invalid backend" do
      {:error, :invalid_backend} = Autocomplete.suggest("test", backend: :invalid)
    end

    test "handles timeout option" do
      with_cassette "autocomplete_duckduckgo_elixir_timeout" do
        {:ok, suggestions} = Autocomplete.suggest("elixir", timeout: 10_000)
        assert is_list(suggestions)
      end
    end
  end
end
