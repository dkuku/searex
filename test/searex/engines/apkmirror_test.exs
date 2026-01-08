defmodule Searex.Engines.ApkMirrorTest do
  use SearexCase, async: false

  alias Searex.Engines.ApkMirror
  alias Searex.Results.SearchResult

  describe "tags/0" do
    test "returns expected tags" do
      assert ApkMirror.tags() == ~w[files apps android]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = ApkMirror.about()

      assert about.website == "https://www.apkmirror.com"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = ApkMirror.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["files", "apps"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end

  describe "parse_request/3" do
    test "returns suggestions for query" do
      with_cassette "apkmirror_osm" do
        {:ok, response} = ApkMirror.request("osm")
        parsed_response = ApkMirror.response(response)

        assert Enum.take(
                 parsed_response,
                 3
               ) == [
                 %SearchResult{
                   url:
                     "https://www.apkmirror.com/apk/osmand/osmand-f-droid-version/osmand-f-droid-version-5-2-13-release/#downloads",
                   title: "OsmAnd~ (f-droid version) 5.2.13",
                   content: "",
                   thumbnail:
                     "https://www.apkmirror.com/wp-content/themes/APKMirror/ap_resize/ap_resize.php?src=https%3A%2F%2Fdownloadr2.apkmirror.com%2Fwp-content%2Fuploads%2F2024%2F05%2F17%2F66484d0e8f3d3_net.osmand.plus.png&w=32&h=32&q=100",
                   published_date: nil,
                   suggestion: nil,
                   answer: nil,
                   metadata: nil,
                   author: nil,
                   category: nil,
                   engine: "apkmirror",
                   score: 0.0,
                   positions: []
                 },
                 %SearchResult{
                   url:
                     "https://www.apkmirror.com/apk/osmand/maps-navigation-osmand/osmand-maps-gps-offline-5-2-13-release/#downloads",
                   title: "OsmAnd — Maps & GPS Offline 5.2.13",
                   content: "",
                   thumbnail:
                     "https://www.apkmirror.com/wp-content/themes/APKMirror/ap_resize/ap_resize.php?src=https%3A%2F%2Fdownloadr2.apkmirror.com%2Fwp-content%2Fuploads%2F2019%2F07%2F5d261c962e432.png&w=32&h=32&q=100",
                   published_date: nil,
                   suggestion: nil,
                   answer: nil,
                   metadata: nil,
                   author: nil,
                   category: nil,
                   engine: "apkmirror",
                   score: 0.0,
                   positions: []
                 },
                 %SearchResult{
                   url:
                     "https://www.apkmirror.com/apk/osmand/maps-navigation-osmand/osmand-maps-gps-offline-5-2-9-release/#downloads",
                   title: "OsmAnd — Maps & GPS Offline 5.2.9 beta",
                   content: "",
                   thumbnail:
                     "https://www.apkmirror.com/wp-content/themes/APKMirror/ap_resize/ap_resize.php?src=https%3A%2F%2Fdownloadr2.apkmirror.com%2Fwp-content%2Fuploads%2F2019%2F07%2F5d261c962e432.png&w=32&h=32&q=100",
                   published_date: nil,
                   suggestion: nil,
                   answer: nil,
                   metadata: nil,
                   author: nil,
                   category: nil,
                   engine: "apkmirror",
                   score: 0.0,
                   positions: []
                 }
               ]
      end
    end
  end
end
