defmodule Searex.Engines.DeezerTest do
  use SearexCase, async: false

  alias Searex.Engines.Deezer

  describe "tags/0" do
    test "returns expected tags" do
      assert Deezer.tags() == ~w[music audio streaming]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Deezer.about()

      assert about.website == "https://deezer.com"
      assert about.wikidata_id == "Q602243"
      assert about.official_api_documentation == "https://developers.deezer.com/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Deezer.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["music"]
      assert config.results_per_page == 25
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
