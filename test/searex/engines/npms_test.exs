defmodule Searex.Engines.NpmsTest do
  use SearexCase, async: false

  alias Searex.Engines.Npms

  describe "tags/0" do
    test "returns expected tags" do
      assert Npms.tags() == ~w[it packages javascript]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Npms.about()

      assert about.website == "https://npms.io/"
      assert about.wikidata_id == "Q7067518"
      assert about.official_api_documentation == "https://api-docs.npms.io/"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Npms.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["it", "packages"]
      assert config.results_per_page == 25
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
