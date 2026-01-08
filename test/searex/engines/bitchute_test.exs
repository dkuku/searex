defmodule Searex.Engines.BitchuteTest do
  use SearexCase, async: false

  alias Searex.Engines.Bitchute

  describe "tags/0" do
    test "returns expected tags" do
      assert Bitchute.tags() == ~w[videos video hosting]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Bitchute.about()

      assert about.website == "https://bitchute.com"
      assert about.wikidata_id == "Q45287179"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Bitchute.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["videos"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
