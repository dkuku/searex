defmodule Searex.Engines.GitHubTest do
  use SearexCase, async: false

  alias Searex.Engines.GitHub
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = GitHub.about()

      assert about.website == "https://github.com"
      assert about.wikidata_id == "Q364"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = GitHub.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 30
      assert config.max_page == 34
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert GitHub.tags() == ~w[it repositories github]
    end
  end

  describe "request/2" do
    test "makes successful request to GitHub API" do
      with_cassette "github_elixir" do
        {:ok, response} = GitHub.request("elixir")

        assert response.status == 200
        assert is_map(response.body)
        assert Map.has_key?(response.body, "items")
      end
    end

    test "handles pagination parameters" do
      with_cassette "github_elixir_page2" do
        {:ok, response} = GitHub.request("elixir", %{"pageno" => 2})

        assert response.status == 200
        assert is_map(response.body)
      end
    end

    test "handles sort parameters" do
      with_cassette "github_elixir_updated" do
        {:ok, response} = GitHub.request("elixir", %{"sort" => "updated"})

        assert response.status == 200
        assert is_map(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses GitHub API response correctly" do
      mock_response = %{
        "items" => [
          %{
            "full_name" => "elixir-lang/elixir",
            "html_url" => "https://github.com/elixir-lang/elixir",
            "description" =>
              "Elixir is a dynamic, functional language designed for building maintainable and scalable applications",
            "owner" => %{"login" => "elixir-lang"},
            "created_at" => "2011-01-09T22:05:06Z",
            "language" => "Elixir",
            "stargazers_count" => 24_000,
            "forks_count" => 3200,
            "open_issues_count" => 150
          }
        ]
      }

      [result] = GitHub.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "elixir-lang/elixir"
      assert result.url == "https://github.com/elixir-lang/elixir"
      assert result.content =~ "Elixir is a dynamic, functional language"
      assert result.author == "elixir-lang"
      assert result.engine == "github"
      assert result.metadata =~ "Language: Elixir"
      assert result.metadata =~ "⭐ 24000"
      assert result.metadata =~ "🍴 3200"
      assert result.metadata =~ "🐛 150"
    end

    test "handles repositories without description" do
      mock_response = %{
        "items" => [
          %{
            "full_name" => "test/repo",
            "html_url" => "https://github.com/test/repo",
            "description" => nil,
            "owner" => %{"login" => "test"},
            "created_at" => "2020-01-01T00:00:00Z",
            "language" => nil,
            "stargazers_count" => 0,
            "forks_count" => 0,
            "open_issues_count" => 0
          }
        ]
      }

      [result] = GitHub.response(mock_response)

      assert result.content == ""
      assert result.metadata == "🐛 0 • 🍴 0 • ⭐ 0"
    end
  end
end
