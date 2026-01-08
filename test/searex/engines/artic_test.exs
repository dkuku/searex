defmodule Searex.Engines.ArticTest do
  use SearexCase, async: false

  alias Searex.Engines.Artic

  describe "tags/0" do
    test "returns expected tags" do
      assert Artic.tags() == ~w[images art museum]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Artic.about()

      assert about.website == "https://www.artic.edu"
      assert about.wikidata_id == "Q239303"
      assert about.official_api_documentation == "http://api.artic.edu/docs/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Artic.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["images"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
