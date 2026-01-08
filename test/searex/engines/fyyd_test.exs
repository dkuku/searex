defmodule Searex.Engines.FyydTest do
  use SearexCase, async: false

  alias Searex.Engines.Fyyd
  alias Searex.Results.SearchResult

  describe "tags/0" do
    test "returns expected tags" do
      assert Fyyd.tags() == ~w[podcast audio]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Fyyd.about()

      assert about.website == "https://fyyd.de"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://github.com/eazyliving/fyyd-api"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Fyyd.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 50
    end
  end

  describe "response/1" do
    test "parses fyyd response correctly" do
      mock_response = %{
        "data" => [
          %{
            "htmlURL" => "https://www.nature.com/nature/podcast",
            "title" => "Nature Podcast",
            "description" => "The Nature Podcast brings you the best stories",
            "smallImageURL" => "https://example.com/image.jpg",
            "status_since" => "2024-01-15 00:00:00",
            "rank" => 100,
            "episode_count" => 500
          }
        ]
      }

      results = Fyyd.response(mock_response)

      assert is_list(results)
      assert length(results) == 1

      result = List.first(results)
      assert %SearchResult{} = result
      assert result.title == "Nature Podcast"
      assert result.url == "https://www.nature.com/nature/podcast"
      assert result.engine == "fyyd"
      assert result.metadata =~ "Rank: 100"
      assert result.metadata =~ "500 episodes"
    end

    test "handles empty response" do
      assert Fyyd.response(%{}) == []
      assert Fyyd.response(%{"data" => []}) == []
    end
  end
end
