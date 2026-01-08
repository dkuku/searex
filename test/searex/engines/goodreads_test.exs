defmodule Searex.Engines.GoodreadsTest do
  use SearexCase, async: false

  alias Searex.Engines.Goodreads

  describe "tags/0" do
    test "returns expected tags" do
      assert Goodreads.tags() == ~w[books literature reading]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Goodreads.about()

      assert about.website == "https://www.goodreads.com"
      assert about.wikidata_id == "Q2359213"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Goodreads.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
