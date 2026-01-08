defmodule Searex.Engines.DuckDuckGoTest do
  use SearexCase, async: false

  alias Searex.Engines.DuckDuckGo
  alias Searex.Results.SearchResult

  describe "about/0" do
    test "returns engine information" do
      about = DuckDuckGo.about()

      assert about.website == "https://duckduckgo.com"
      assert about.wikidata_id == "Q12805"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = DuckDuckGo.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["general", "web"]
      assert config.results_per_page == 30
      assert config.safesearch == true
      assert config.language_support == true
      assert config.max_page == 10
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert DuckDuckGo.tags() == ~w[general web]
    end
  end

  describe "request/2" do
    test "makes successful request to DuckDuckGo" do
      with_cassette "duckduckgo" do
        {:ok, response} = DuckDuckGo.request("elixir programming", %{})

        assert response.status == 200
        assert is_binary(response.body)
      end
    end

    test "handles pagination" do
      with_cassette "duckduckgo" do
        {:ok, response} = DuckDuckGo.request("test", %{"pageno" => 2})

        assert response.status == 200
        assert is_binary(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses DuckDuckGo HTML response correctly" do
      # Use real HTML that matches the expected structure
      mock_html = """
      <!DOCTYPE html>
      <html>
      <head><title>Test</title></head>
      <body>
        <div class="result results_links_deep">
          <div class="result__title">
            <a href="https://example.com/page">Example Page</a>
          </div>
          <div class="result__snippet">
            This is a sample search result
          </div>
        </div>
      </body>
      </html>
      """

      results = DuckDuckGo.response(mock_html)

      assert is_list(results)
      assert length(results) == 1

      result = List.first(results)
      assert %SearchResult{} = result
      assert result.title == "Example Page"
      assert result.url == "https://example.com/page"
      assert result.content == "This is a sample search result"
      assert result.engine == "duckduckgo"
    end

    test "handles multiple results" do
      mock_html = """
      <!DOCTYPE html>
      <html>
      <head><title>Test</title></head>
      <body>
        <div class="result results_links_deep">
          <div class="result__title">
            <a href="https://example.com/page1">Result 1</a>
          </div>
          <div class="result__snippet">First result</div>
        </div>
        <div class="result results_links_deep">
          <div class="result__title">
            <a href="https://example.com/page2">Result 2</a>
          </div>
          <div class="result__snippet">Second result</div>
        </div>
      </body>
      </html>
      """

      results = DuckDuckGo.response(mock_html)

      assert length(results) == 2
      assert List.first(results).title == "Result 1"
      assert List.last(results).title == "Result 2"
    end

    test "handles empty results" do
      # Empty HTML returns empty list
      assert DuckDuckGo.response("<!DOCTYPE html><html><body></body></html>") == []
      assert DuckDuckGo.response("") == []
    end
  end
end
