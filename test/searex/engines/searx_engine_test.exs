defmodule Searex.Engines.SearxEngineTest do
  use SearexCase, async: false

  alias Searex.Engines.SearxEngine

  describe "tags/0" do
    test "returns expected tags" do
      assert SearxEngine.tags() == ~w[general web meta]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = SearxEngine.about()

      assert about.website == "https://github.com/searxng/searxng"
      assert about.wikidata_id == "Q17639196"
      assert about.official_api_documentation == "https://docs.searxng.org/dev/search_api.html"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = SearxEngine.config()

      assert config.paging == true
      assert config.time_range_support == true
      assert config.categories == ["general", "web"]
      assert config.results_per_page == 10
      assert config.safesearch == true
      assert config.language_support == true
      assert config.max_page == 10
    end
  end
end
