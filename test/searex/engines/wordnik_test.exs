defmodule Searex.Engines.WordnikTest do
  use SearexCase, async: false

  alias Searex.Engines.Wordnik

  describe "tags/0" do
    test "returns expected tags" do
      assert Wordnik.tags() == ~w[dictionaries define]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Wordnik.about()

      assert about.website == "https://www.wordnik.com"
      assert about.wikidata_id == "Q8034401"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Wordnik.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["dictionaries", "define"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
