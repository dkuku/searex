defmodule Searex.Engines.GiteaTest do
  use SearexCase, async: false

  alias Searex.Engines.Gitea
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = Gitea.about()

      assert about.website == "https://gitea.com"
      assert about.wikidata_id == "Q34267934"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = Gitea.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 30
      assert config.max_page == 50
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert Gitea.tags() == ~w[it repositories gitea]
    end
  end

  describe "request/2" do
    test "makes successful request to Gitea API" do
      with_cassette "gitea_elixir" do
        {:ok, response} = Gitea.request("elixir")

        assert response.status == 200
        assert is_map(response.body)
        assert Map.has_key?(response.body, "data")
      end
    end

    test "handles sort parameters" do
      with_cassette "gitea_elixir_updated" do
        {:ok, response} = Gitea.request("elixir", %{"sort" => "updated"})

        assert response.status == 200
        assert is_map(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses Gitea API response correctly" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "go-gitea/gitea",
            "html_url" => "https://gitea.com/go-gitea/gitea",
            "description" => "Git with a cup of tea",
            "owner" => %{"login" => "go-gitea"},
            "created_at" => "2016-11-01T09:03:59Z",
            "language" => "Go",
            "stars_count" => 44_000,
            "forks_count" => 5400,
            "open_issues_count" => 2200,
            "private" => false
          }
        ]
      }

      [result] = Gitea.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "go-gitea/gitea"
      assert result.url == "https://gitea.com/go-gitea/gitea"
      assert result.content == "Git with a cup of tea"
      assert result.author == "go-gitea"
      assert result.engine == "gitea"
      assert result.metadata =~ "Language: Go"
      assert result.metadata =~ "⭐ 44000"
      assert result.metadata =~ "🍴 5400"
      assert result.metadata =~ "🐛 2200"
      assert result.metadata =~ "🌐 Public"
    end

    test "handles private repositories" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "user/private-repo",
            "html_url" => "https://gitea.com/user/private-repo",
            "description" => "Private repository",
            "owner" => %{"login" => "user"},
            "created_at" => "2020-01-01T00:00:00Z",
            "private" => true,
            "stars_count" => 0,
            "forks_count" => 0,
            "open_issues_count" => 0
          }
        ]
      }

      [result] = Gitea.response(mock_response)

      assert result.metadata =~ "🔒 Private"
    end
  end
end
