defmodule Searex.Engines.YandexMusicTest do
  use SearexCase, async: false

  alias Searex.Engines.YandexMusic

  describe "tags/0" do
    test "returns expected tags" do
      assert YandexMusic.tags() == ~w[music audio russian]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = YandexMusic.about()

      assert about.website == "https://music.yandex.ru"
      assert about.wikidata_id == "Q4537983"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = YandexMusic.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["music"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end
end
