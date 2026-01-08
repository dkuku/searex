defmodule Searex.Engines.FindThatMemeTest do
  use SearexCase, async: false

  alias Searex.Engines.FindThatMeme

  describe "tags/0" do
    test "returns expected tags" do
      assert FindThatMeme.tags() == ~w[images memes]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = FindThatMeme.about()

      assert about.website == "https://findthatmeme.com"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = FindThatMeme.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["images"]
      assert config.results_per_page == 50
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
