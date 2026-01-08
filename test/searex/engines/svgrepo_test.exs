defmodule Searex.Engines.SvgrepoTest do
  use SearexCase, async: false

  alias Searex.Engines.Svgrepo
  alias Searex.Results.Image

  describe "tags/0" do
    test "returns expected tags" do
      assert Svgrepo.tags() == ~w[images icons svg]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Svgrepo.about()

      assert about.website == "https://www.svgrepo.com"
      assert about.wikidata_id == "Q5419374"
      assert about.official_api_documentation == "https://www.svgrepo.com/api"
      assert about.use_official_api == false
      assert about.require_api_key == false
      assert about.results == "HTML"
      assert about.status == :broken
      assert about.skip_reason == "Bot protection"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Svgrepo.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["images", "icons"]
      assert config.results_per_page == 20
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end

  describe "response/1" do
    test "parses svgrepo HTML response correctly" do
      mock_html = """
      <!DOCTYPE html>
      <html>
      <body>
        <div class="style_nodeListing__7Nmro">
          <div>
            <a href="/vectors/user-icon/1/" title="User Icon SVG File">
              <img src="https://svgrepo.com/svg/user-icon.svg">
            </a>
          </div>
          <div>
            <a href="/vectors/home-icon/1/" title="Home Icon SVG File">
              <img src="https://svgrepo.com/svg/home-icon.svg">
            </a>
          </div>
        </div>
      </body>
      </html>
      """

      results = Svgrepo.response(mock_html)

      assert is_list(results)
      assert length(results) == 2

      first = Enum.at(results, 0)
      assert %Image{} = first
      assert first.name == "User Icon"
      assert first.url == "https://www.svgrepo.com/vectors/user-icon/1/"
      assert first.engine == "svgrepo"

      second = Enum.at(results, 1)
      assert second.name == "Home Icon"
    end

    test "handles empty response" do
      assert Svgrepo.response("") == []
      assert Svgrepo.response("<!DOCTYPE html><html><body></body></html>") == []
    end
  end
end
