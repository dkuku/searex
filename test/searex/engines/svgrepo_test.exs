defmodule Searex.Engines.SvgrepoTest do
  use SearexCase, async: false

  alias Searex.Engines.Svgrepo
  alias Searex.Results.Image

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
