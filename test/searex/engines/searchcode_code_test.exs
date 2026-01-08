defmodule Searex.Engines.SearchcodeCodeTest do
  use SearexCase, async: false

  alias Searex.Engines.SearchcodeCode

  describe "tags/0" do
    test "returns expected tags" do
      assert SearchcodeCode.tags() == ~w[it code programming]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = SearchcodeCode.about()

      assert about.website == "https://searchcode.com/"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://searchcode.com/api/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = SearchcodeCode.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["it"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
