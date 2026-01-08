defmodule Searex.Engines.FDroidTest do
  use SearexCase, async: false

  alias Searex.Engines.FDroid
  alias Searex.Results.SearchResult

  describe "tags/0" do
    test "returns expected tags" do
      assert FDroid.tags() == ~w[files apps android foss]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = FDroid.about()

      assert about.website == "https://f-droid.org/"
      assert about.wikidata_id == "Q1386210"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = FDroid.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["files", "apps"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end

  describe "request/2" do
    test "returns response for query" do
      with_cassette "fdroid_elixir" do
        {:ok, response} = FDroid.request("elixir")
        parsed_response = FDroid.response(response)

        assert parsed_response ==
                 [
                   %SearchResult{
                     url: "https://f-droid.org/packages/de.storchp.opentracks.osmplugin",
                     title: "OSM Dashboard for OpenTracks",
                     content: "OpenStreetMap dashboard for OpenTracks - Apache-2.0",
                     thumbnail:
                       "https://ftp.fau.de/fdroid/repo/de.storchp.opentracks.osmplugin/en-US/icon_sWZlpOFdTB8Ou7UySyx5XJacRlOa97TRC5IHqq4r8l8=.png",
                     published_date: nil,
                     suggestion: nil,
                     answer: nil,
                     metadata: nil,
                     author: nil,
                     category: nil,
                     engine: "fdroid",
                     score: 0.0,
                     positions: []
                   },
                   %SearchResult{
                     url: "https://f-droid.org/packages/org.joinmastodon.android",
                     title: "Mastodon",
                     content: "Where conversations happen - GPL-3.0-only",
                     thumbnail:
                       "https://ftp.fau.de/fdroid/repo/org.joinmastodon.android/en-US/icon_te-MFDC5l8l08UoJQJc9rV1kmkZHdMR7OB02cCV3sCA=.png",
                     published_date: nil,
                     suggestion: nil,
                     answer: nil,
                     metadata: nil,
                     author: nil,
                     category: nil,
                     engine: "fdroid",
                     score: 0.0,
                     positions: []
                   }
                 ]
      end
    end
  end
end
