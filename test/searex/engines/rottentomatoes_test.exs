defmodule Searex.Engines.RottentomatoesTest do
  use SearexCase, async: false

  alias Searex.Engines.Rottentomatoes

  describe "tags/0" do
    test "returns expected tags" do
      assert Rottentomatoes.tags() == ~w[movies film reviews]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Rottentomatoes.about()

      assert about.website == "https://www.rottentomatoes.com/"
      assert about.wikidata_id == "Q105584"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Rottentomatoes.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["movies"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
