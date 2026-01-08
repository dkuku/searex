defmodule Searex.Engines.MixcloudTest do
  use SearexCase, async: false

  alias Searex.Engines.Mixcloud

  describe "tags/0" do
    test "returns expected tags" do
      assert Mixcloud.tags() == ~w[music audio]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Mixcloud.about()

      assert about.website == "https://www.mixcloud.com/"
      assert about.wikidata_id == "Q6883832"
      assert about.official_api_documentation == "http://www.mixcloud.com/developers/"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Mixcloud.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["music"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
