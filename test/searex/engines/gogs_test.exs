defmodule Searex.Engines.GogsTest do
  use SearexCase, async: false

  alias Searex.Engines.Gogs
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = Gogs.about()

      assert about.website == "https://gogs.io"
      assert about.wikidata_id == "Q18127056"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = Gogs.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 30
      assert config.max_page == 50
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert Gogs.tags() == ~w[it repositories gogs]
    end
  end

  describe "response/1" do
    test "parses Gogs API response with data wrapper correctly" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "gogs/gogs",
            "html_url" => "https://try.gogs.io/gogs/gogs",
            "description" => "Gogs is a painless self-hosted Git service",
            "owner" => %{"login" => "gogs"},
            "created_at" => "2014-02-12T15:00:00Z",
            "language" => "Go",
            "stars_count" => 45_000,
            "forks_count" => 4800,
            "open_issues_count" => 900,
            "private" => false,
            "default_branch" => "main"
          }
        ]
      }

      [result] = Gogs.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "gogs/gogs"
      assert result.url == "https://try.gogs.io/gogs/gogs"
      assert result.content == "Gogs is a painless self-hosted Git service"
      assert result.author == "gogs"
      assert result.engine == "gogs"
      assert result.metadata =~ "Language: Go"
      assert result.metadata =~ "⭐ 45000"
      assert result.metadata =~ "🍴 4800"
      assert result.metadata =~ "🐛 900"
      assert result.metadata =~ "🌐 Public"
      assert result.metadata =~ "Branch: main"
      assert result.metadata =~ "Instance: try.gogs.io"
    end

    test "parses Gogs API response with direct array correctly" do
      mock_response = [
        %{
          "full_name" => "user/repo",
          "html_url" => "https://try.gogs.io/user/repo",
          "description" => "Test repository",
          "owner" => %{"username" => "user"},
          "created_at" => "2020-01-01T00:00:00Z",
          "stars_count" => 5,
          "forks_count" => 1,
          "open_issues_count" => 0,
          "private" => false
        }
      ]

      [result] = Gogs.response(mock_response)

      assert result.title == "user/repo"
      assert result.author == "user"
      assert result.engine == "gogs"
    end

    test "handles different owner field formats" do
      test_cases = [
        {%{"owner" => %{"login" => "test_login"}}, "test_login"},
        {%{"owner" => %{"username" => "test_username"}}, "test_username"},
        {%{"owner_name" => "test_owner_name"}, "test_owner_name"},
        {%{}, "unknown"}
      ]

      for {repo_data, expected_author} <- test_cases do
        base_repo = %{
          "full_name" => "test/repo",
          "html_url" => "https://try.gogs.io/test/repo",
          "description" => "Test",
          "created_at" => "2020-01-01T00:00:00Z",
          "private" => false
        }

        repo = Map.merge(base_repo, repo_data)
        mock_response = %{"data" => [repo]}

        [result] = Gogs.response(mock_response)
        assert result.author == expected_author
      end
    end

    test "handles repositories from different instances" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "user/project",
            "html_url" => "https://git.example.com/user/project",
            "description" => "Test project",
            "owner" => %{"login" => "user"},
            "created_at" => "2020-01-01T00:00:00Z",
            "private" => false,
            "stars_count" => 10,
            "forks_count" => 2,
            "open_issues_count" => 1
          }
        ]
      }

      [result] = Gogs.response(mock_response)

      assert result.metadata =~ "Instance: git.example.com"
    end
  end
end
