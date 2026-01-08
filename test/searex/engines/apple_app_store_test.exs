defmodule Searex.Engines.AppleAppStoreTest do
  use SearexCase, async: false

  alias Searex.Engines.AppleAppStore
  alias Searex.Results.SearchResult

  describe "about/0" do
    test "returns engine information" do
      about = AppleAppStore.about()

      assert about.website == "https://www.apple.com/app-store/"
      assert about.wikidata_id == "Q368215"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = AppleAppStore.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["files", "apps"]
      assert config.results_per_page == 30
      assert config.safesearch == true
      assert config.language_support == false
      assert config.max_page == 200
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert AppleAppStore.tags() == ~w[apps apple ios itunes]
    end
  end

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
