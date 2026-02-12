defmodule Searex.Engines.DummyOfflineTest do
  use SearexCase, async: false

  alias Searex.Engines.DummyOffline
  alias Searex.Results.SearchResult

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
