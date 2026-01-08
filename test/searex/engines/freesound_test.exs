defmodule Searex.Engines.FreesoundTest do
  use SearexCase, async: false

  alias Searex.Engines.Freesound

  describe "tags/0" do
    test "returns expected tags" do
      assert Freesound.tags() == ~w[music audio sound]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Freesound.about()

      assert about.website == "https://freesound.org"
      assert about.wikidata_id == "Q835703"
      assert about.official_api_documentation == "https://freesound.org/docs/api"
      assert about.use_official_api == true
      assert about.require_api_key == true
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Freesound.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["music", "audio"]
      assert config.results_per_page == 15
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
