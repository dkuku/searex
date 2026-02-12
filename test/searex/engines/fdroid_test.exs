defmodule Searex.Engines.FDroidTest do
  use SearexCase, async: false

  alias Searex.Engines.FDroid
  alias Searex.Results.SearchResult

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
