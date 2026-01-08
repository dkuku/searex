defmodule Searex.Engines.UnsplashTest do
  use SearexCase, async: false

  alias Searex.Engines.Unsplash

  describe "tags/0" do
    test "returns expected tags" do
      assert Unsplash.tags() == ~w[images photos photography]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Unsplash.about()

      assert about.website == "https://unsplash.com"
      assert about.wikidata_id == "Q28233552"
      assert about.official_api_documentation == "https://unsplash.com/developers"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Unsplash.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["images"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
