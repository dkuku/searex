defmodule Searex.Engines.OpenverseTest do
  use SearexCase, async: false

  alias Searex.Engines.Openverse

  describe "tags/0" do
    test "returns expected tags" do
      assert Openverse.tags() == ~w[images creative_commons]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Openverse.about()

      assert about.website == "https://openverse.org/"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://api.openverse.org/v1/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Openverse.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["images"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 50
    end
  end

  # Request tests are skipped as they require external API access
  # describe "request/2" do
  #   test "works" do
  #     with_cassette "openverse_nature" do
  #       data =
  #         "nature"
  #         |> Openverse.request()
  #         |> then(fn {:ok, response} -> response.body end)
  #         |> Openverse.response()
  #         |> Enum.at(0)
  #
  #       assert data ==
  #                %Searex.Results.Image{
  #                  creators: [{"@Doug88888", "https://www.flickr.com/photos/29468339@N02"}],
  #                  engine: "openverse",
  #                  height: 683,
  #                  keywords: ["nature", "flickr"],
  #                  licenses: ["by-nc-sa"],
  #                  matched_terms: [],
  #                  metadata: %{},
  #                  name: "Nature",
  #                  nsfw: false,
  #                  positions: [],
  #                  published: "2020-04-21T09:32:29.716815Z",
  #                  score: 0.0,
  #                  thumbnail: "https://api.openverse.org/v1/images/...",
  #                  url: "https://www.flickr.com/photos/29468339@N02/4507525840",
  #                  version: nil,
  #                  width: 1024
  #                }
  #     end
  #   end
  # end
end
