defmodule Searex.Engines.X337Test do
  use SearexCase, async: false

  alias Searex.Engines.X337

  describe "tags/0" do
    test "returns expected tags" do
      assert X337.tags() == ~w[files torrents]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = X337.about()

      assert about.website == "https://1337x.to/"
      assert about.wikidata_id == "Q28134166"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = X337.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["files"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
