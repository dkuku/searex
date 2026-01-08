defmodule Searex.Engines.EmojipediaTest do
  use SearexCase, async: false

  alias Searex.Engines.Emojipedia

  describe "tags/0" do
    test "returns expected tags" do
      assert Emojipedia.tags() == ~w[emoji unicode]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Emojipedia.about()

      assert about.website == "https://emojipedia.org"
      assert about.wikidata_id == "Q22908129"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Emojipedia.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == []
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
