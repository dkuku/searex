defmodule Searex.Engines.DummyOfflineTest do
  use SearexCase, async: false

  alias Searex.Engines.DummyOffline
  alias Searex.Results.SearchResult

  describe "about/0" do
    test "returns engine information" do
      about = DummyOffline.about()

      assert about.website == nil
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = DummyOffline.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["test"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert DummyOffline.tags() == ~w[test offline]
    end
  end

  describe "request/2" do
    test "returns mock response without HTTP request" do
      {:ok, response} = DummyOffline.request("test query", %{})

      assert response.status == 200
      assert is_binary(response.body)
      assert response.body =~ "test query"
    end
  end

  describe "response/1" do
    test "parses HTML body and returns results" do
      body = "<html><body><div>Test</div></body></html>"
      results = DummyOffline.response(body)

      assert length(results) == 1
      result = List.first(results)
      assert %SearchResult{} = result
      assert result.engine == "dummy_offline"
    end

    test "returns empty list for non-binary input" do
      assert DummyOffline.response(nil) == []
      assert DummyOffline.response(123) == []
      assert DummyOffline.response(%{}) == []
    end
  end
end
