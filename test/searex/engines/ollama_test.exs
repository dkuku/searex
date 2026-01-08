defmodule Searex.Engines.OllamaTest do
  use SearexCase, async: false

  alias Searex.Engines.Ollama

  describe "tags/0" do
    test "returns expected tags" do
      assert Ollama.tags() == ~w[it repos ai models]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Ollama.about()

      assert about.website == "https://ollama.com"
      assert about.wikidata_id == "Q124636097"
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Ollama.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["it", "repos"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end
end
