defmodule Searex.Engines.HackerNewsTest do
  use SearexCase, async: false

  alias Searex.Engines.HackerNews
  alias Searex.Results.SearchResult

  describe "request/2" do
    test "makes successful request to Hacker News API" do
      with_cassette "hacker_news_elixir" do
        {:ok, response} = HackerNews.request("elixir")

        assert response.status == 200
        assert is_map(response.body)
        assert Map.has_key?(response.body, "hits")
      end
    end

    test "handles pagination" do
      with_cassette "hacker_news_elixir_page2" do
        {:ok, response} = HackerNews.request("elixir", %{"pageno" => 2})

        assert response.status == 200
        assert is_map(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses Algolia API response correctly" do
      mock_response = %{
        "hits" => [
          %{
            "objectID" => "12345",
            "title" => "Test Article",
            "url" => "https://example.com/article",
            "author" => "testuser",
            "points" => 42,
            "num_comments" => 10,
            "created_at_i" => 1_735_000_000
          }
        ]
      }

      [result] = HackerNews.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "Test Article"
      assert result.url == "https://example.com/article"
      assert result.author == "testuser"
      assert result.engine == "hackernews"
      assert result.metadata =~ "points: 42"
      assert result.metadata =~ "comments: 10"
    end

    test "handles story without URL" do
      mock_response = %{
        "hits" => [
          %{
            "objectID" => "12346",
            "title" => nil,
            "url" => nil,
            "author" => "asker",
            "points" => 5,
            "num_comments" => 3,
            "created_at_i" => 1_735_000_000
          }
        ]
      }

      [result] = HackerNews.response(mock_response)

      assert result.title == "author: asker"
      assert result.url =~ "news.ycombinator.com/item?id=12346"
    end

    test "handles empty results" do
      assert HackerNews.response(%{"hits" => []}) == []
      assert HackerNews.response(%{}) == []
      assert HackerNews.response(nil) == []
    end
  end
end
