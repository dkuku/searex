defmodule Searex.Engines.CodebergTest do
  use SearexCase, async: false

  alias Searex.Engines.Codeberg
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = Codeberg.about()

      assert about.website == "https://codeberg.org"
      assert about.wikidata_id == "Q78877535"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = Codeberg.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 30
      assert config.max_page == 50
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert Codeberg.tags() == ~w[it repositories codeberg forgejo]
    end
  end

  describe "request/2" do
    test "makes successful request to Codeberg API" do
      with_cassette "codeberg_searex" do
        {:ok, response} = Codeberg.request("searex")

        assert response.status == 200
        assert is_map(response.body)
        assert Map.has_key?(response.body, "data")
      end
    end

    test "handles pagination parameters" do
      with_cassette "codeberg_searex_page2" do
        {:ok, response} = Codeberg.request("searex", %{"pageno" => 2})

        assert response.status == 200
        assert is_map(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses Codeberg API response correctly" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "Codeberg/Community",
            "html_url" => "https://codeberg.org/Codeberg/Community",
            "description" => "Codeberg community repository",
            "owner" => %{"login" => "Codeberg"},
            "created_at" => "2019-07-10T15:00:00Z",
            "language" => "Markdown",
            "stars_count" => 150,
            "forks_count" => 25,
            "open_issues_count" => 10,
            "private" => false,
            "default_branch" => "main"
          }
        ]
      }

      [result] = Codeberg.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "Codeberg/Community"
      assert result.url == "https://codeberg.org/Codeberg/Community"
      assert result.content == "Codeberg community repository"
      assert result.author == "Codeberg"
      assert result.engine == "codeberg"
      assert result.metadata =~ "Language: Markdown"
      assert result.metadata =~ "⭐ 150"
      assert result.metadata =~ "🍴 25"
      assert result.metadata =~ "🐛 10"
      assert result.metadata =~ "🌐 Public"
      assert result.metadata =~ "Branch: main"
    end

    test "handles repositories without optional fields" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "user/minimal-repo",
            "html_url" => "https://codeberg.org/user/minimal-repo",
            "description" => nil,
            "owner" => %{"login" => "user"},
            "created_at" => "2020-01-01T00:00:00Z",
            "private" => false
          }
        ]
      }

      [result] = Codeberg.response(mock_response)

      assert result.content == ""
      assert result.metadata == "🌐 Public"
    end
  end
end
