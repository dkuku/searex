defmodule Searex.Engines.LibretranslateTest do
  use SearexCase, async: false

  alias Searex.Engines.Libretranslate

  describe "tags/0" do
    test "returns expected tags" do
      assert Libretranslate.tags() == ~w[general translate]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Libretranslate.about()

      assert about.website == "https://libretranslate.com"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://libretranslate.com/docs/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Libretranslate.config()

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
