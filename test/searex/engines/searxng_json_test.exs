defmodule Searex.Engines.SearxngJsonTest do
  use SearexCase, async: false

  alias Searex.Engines.SearxngJson
  alias Searex.Results.SearchResult

  describe "about/0" do
    test "returns engine information" do
      about = SearxngJson.about()

      assert about.website == "https://docs.searxng.org/"
      assert about.wikidata_id == nil
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = SearxngJson.config()

      assert config.paging == true
      assert config.time_range_support == true
      assert config.categories == ["general", "web"]
      assert config.safesearch == true
      assert config.language_support == true
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert SearxngJson.tags() == ~w[general web]
    end
  end

  describe "response/1" do
    test "parses searxng JSON response correctly" do
      mock_response = %{
        "results" => [
          %{
            "title" => "Elixir Programming Language",
            "url" => "https://elixir-lang.org",
            "content" => "Elixir is a dynamic, functional language"
          },
          %{
            "title" => "Phoenix Framework",
            "url" => "https://www.phoenixframework.org",
            "content" => "The Phoenix Framework for web applications"
          }
        ]
      }

      results = SearxngJson.response(mock_response)

      assert is_list(results)
      assert length(results) == 2

      first = Enum.at(results, 0)
      assert %SearchResult{} = first
      assert first.title == "Elixir Programming Language"
      assert first.url == "https://elixir-lang.org"
      assert first.engine == "searxng"

      second = Enum.at(results, 1)
      assert second.title == "Phoenix Framework"
      assert second.url == "https://www.phoenixframework.org"
    end

    test "handles empty response" do
      assert SearxngJson.response(%{"results" => []}) == []
    end
  end
end
