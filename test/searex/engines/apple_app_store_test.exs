defmodule Searex.Engines.AppleAppStoreTest do
  use SearexCase, async: false

  alias Searex.Engines.AppleAppStore
  alias Searex.Results.SearchResult

  describe "response/1" do
    test "parses iTunes API response correctly" do
      mock_response = %{
        "results" => [
          %{
            "trackName" => "Test App",
            "trackViewUrl" => "https://apps.apple.com/app/test/id123456",
            "description" => "A test application",
            "sellerName" => "Test Developer",
            "artworkUrl100" => "https://example.com/icon.png",
            "currentVersionReleaseDate" => "2024-01-15T00:00:00Z"
          }
        ]
      }

      [result] = AppleAppStore.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "Test App"
      assert result.url == "https://apps.apple.com/app/test/id123456"
      assert result.content == "A test application"
      assert result.author == "Test Developer"
      assert result.engine == "apple_app_store"
      assert result.thumbnail == "https://example.com/icon.png"
    end

    test "handles empty results" do
      assert AppleAppStore.response(%{"results" => []}) == []
      assert AppleAppStore.response(%{}) == []
      assert AppleAppStore.response(nil) == []
    end

    test "handles missing optional fields" do
      mock_response = %{
        "results" => [
          %{
            "trackName" => "Minimal App",
            "trackViewUrl" => "https://apps.apple.com/app/test",
            "description" => nil,
            "sellerName" => nil,
            "artworkUrl100" => nil,
            "currentVersionReleaseDate" => nil
          }
        ]
      }

      [result] = AppleAppStore.response(mock_response)

      assert result.title == "Minimal App"
      assert result.content == ""
      assert result.author == nil
      assert result.published_date == nil
    end
  end
end
