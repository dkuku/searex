defmodule Searex.Engines.FrinkiacTest do
  use SearexCase, async: false

  alias Searex.Engines.Frinkiac

  describe "tags/0" do
    test "returns expected tags" do
      assert Frinkiac.tags() == ~w[images memes tv]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Frinkiac.about()

      assert about.website == "https://frinkiac.com"
      assert about.wikidata_id == "Q24882614"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Frinkiac.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["images"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
