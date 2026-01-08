defmodule Searex.Engines.CurrencyConvertTest do
  use SearexCase, async: false

  alias Searex.Engines.CurrencyConvert

  describe "tags/0" do
    test "returns expected tags" do
      assert CurrencyConvert.tags() == ~w[general currency]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = CurrencyConvert.about()

      assert about.website == "https://duckduckgo.com/"
      assert about.wikidata_id == "Q12805"
      assert about.official_api_documentation == "https://duckduckgo.com/api"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSONP"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = CurrencyConvert.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 1
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
