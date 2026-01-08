defmodule Searex.Engines.DeepLTest do
  use SearexCase, async: false

  alias Searex.Engines.DeepL

  describe "tags/0" do
    test "returns expected tags" do
      assert DeepL.tags() == ~w[general translate]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = DeepL.about()

      assert about.website == "https://deepl.com"
      assert about.wikidata_id == "Q43968444"
      assert about.official_api_documentation == "https://www.deepl.com/docs-api"
      assert about.use_official_api == true
      assert about.require_api_key == true
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = DeepL.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["general", "translate"]
      assert config.results_per_page == 1
      assert config.safesearch == false
      assert config.language_support == true
      assert config.max_page == 1
    end
  end
end
