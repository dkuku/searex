defmodule Searex.Engines.SelfhstTest do
  use SearexCase, async: false

  alias Searex.Engines.Selfhst

  describe "tags/0" do
    test "returns expected tags" do
      assert Selfhst.tags() == ~w[images icons logos]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Selfhst.about()

      assert about.website == "https://selfh.st/icons/"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://selfh.st/icons-about/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Selfhst.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["images", "icons"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
