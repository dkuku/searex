defmodule Searex.Engines.PyPITest do
  use SearexCase, async: false

  alias Searex.Engines.PyPI
  alias Searex.Results.SearchResult

  describe "about/0" do
    test "returns engine information" do
      about = PyPI.about()

      assert about.website == "https://pypi.org"
      assert about.wikidata_id == "Q2984686"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = PyPI.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["it", "packages"]
      assert config.results_per_page == 25
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert PyPI.tags() == ~w[packages python pypi]
    end
  end

  describe "request/2" do
    test "makes successful request to PyPI" do
      with_cassette "pypi_flask" do
        {:ok, response} = PyPI.request("flask")

        assert response.status == 200
        assert is_binary(response.body)
      end
    end

    test "handles pagination" do
      with_cassette "pypi_flask_page2" do
        {:ok, response} = PyPI.request("flask", %{"pageno" => 2})

        assert response.status == 200
      end
    end
  end

  describe "response/1" do
    test "parses PyPI HTML response correctly" do
      mock_html = """
      <html>
        <body>
          <a class="package-snippet" href="/project/test-package/">
            <h3>
              <span class="package-snippet__name">test-package</span>
              <span class="package-snippet__version">1.2.3</span>
            </h3>
            <time class="package-snippet__created" datetime="2024-01-15T12:00:00Z"></time>
            <p class="package-snippet__description">A test package for testing</p>
          </a>
        </body>
      </html>
      """

      [result] = PyPI.response(%{body: mock_html})

      assert %SearchResult{} = result
      assert result.title == "test-package"
      assert result.url == "https://pypi.org/project/test-package/"
      assert result.content == "A test package for testing"
      assert result.engine == "pypi"
      assert result.metadata == "Version: 1.2.3"
      assert result.published_date
    end

    test "handles multiple packages" do
      mock_html = """
      <html>
        <body>
          <a class="package-snippet" href="/project/pkg1/">
            <h3><span class="package-snippet__name">pkg1</span></h3>
            <p class="package-snippet__description">Package 1</p>
          </a>
          <a class="package-snippet" href="/project/pkg2/">
            <h3><span class="package-snippet__name">pkg2</span></h3>
            <p class="package-snippet__description">Package 2</p>
          </a>
        </body>
      </html>
      """

      results = PyPI.response(%{body: mock_html})

      assert length(results) == 2
      assert List.first(results).title == "pkg1"
      assert List.last(results).title == "pkg2"
    end

    test "handles empty results" do
      assert PyPI.response(%{body: "<html><body></body></html>"}) == []
      assert PyPI.response(%{}) == []
      assert PyPI.response(nil) == []
    end
  end
end
