defmodule Searex.Engines.FyydTest do
  use SearexCase, async: false

  alias Searex.Engines.Fyyd
  alias Searex.Results.SearchResult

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
