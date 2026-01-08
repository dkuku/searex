defmodule Searex.Engines.DummyTest do
  use SearexCase, async: false

  alias Searex.Engines.Dummy

  describe "about/0" do
    test "returns engine information" do
      about = Dummy.about()

      assert about.website == nil
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "empty array"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = Dummy.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 0
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end

  describe "tags/0" do
    test "returns empty tags" do
      assert Dummy.tags() == []
    end
  end
end
