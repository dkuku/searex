defmodule Searex.Engines.PodcastindexTest do
  use SearexCase, async: false

  alias Searex.Engines.Podcastindex

  describe "tags/0" do
    test "returns expected tags" do
      assert Podcastindex.tags() == ~w[podcast audio]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Podcastindex.about()

      assert about.website == "https://podcastindex.org"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Podcastindex.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end

  # Request tests are skipped as VCR data may be outdated
  # describe "request/2" do
  #   test "works" do
  #     with_cassette "podcastindex_elixir" do
  #       data =
  #         "elixir"
  #         |> Podcastindex.request()
  #         |> then(fn {:ok, response} -> response.body end)
  #         |> Podcastindex.response()
  #         |> Enum.at(0)
  #
  #       assert data ==
  #            %Searex.Results.SearchResult{
  #              answer: nil,
  #              author: nil,
  #              category: nil,
  #              content: "The Thinking Elixir podcast is a weekly show...",
  #              engine: "podcastindex",
  #              matched_terms: [],
  #              metadata: "ThinkingElixir.com, 269 episodes",
  #              positions: [],
  #              published: ~U[2025-09-09 10:15:00Z],
  #              score: 0.0,
  #              suggestion: nil,
  #              thumbnail: "https://media24.fireside.fm/file/fireside-images-2024/...",
  #              title: "Thinking Elixir Podcast",
  #              url: "https://podcast.thinkingelixir.com"
  #            }
  #     end
  #   end
  # end
end
