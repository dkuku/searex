defmodule Searex.Engines.GitLabTest do
  use SearexCase, async: false

  alias Searex.Engines.GitLab
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = GitLab.about()

      assert about.website == "https://gitlab.com"
      assert about.wikidata_id == "Q16639197"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = GitLab.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 20
      assert config.max_page == 50
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert GitLab.tags() == ~w[it repositories gitlab]
    end
  end

  describe "response/1" do
    test "parses GitLab API response correctly" do
      mock_response = [
        %{
          "path_with_namespace" => "elixir-lang/elixir",
          "web_url" => "https://gitlab.com/elixir-lang/elixir",
          "description" => "Elixir is a dynamic, functional language",
          "namespace" => %{"name" => "Elixir Language"},
          "created_at" => "2011-01-09T22:05:06Z",
          "default_branch" => "main",
          "star_count" => 1500,
          "forks_count" => 200,
          "open_issues_count" => 50,
          "visibility" => "public"
        }
      ]

      [result] = GitLab.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "elixir-lang/elixir"
      assert result.url == "https://gitlab.com/elixir-lang/elixir"
      assert result.content =~ "Elixir is a dynamic, functional language"
      assert result.author == "Elixir Language"
      assert result.engine == "gitlab"
      assert result.metadata =~ "Branch: main"
      assert result.metadata =~ "⭐ 1500"
      assert result.metadata =~ "🍴 200"
      assert result.metadata =~ "🐛 50"
      assert result.metadata =~ "Visibility: public"
    end

    test "handles projects without optional fields" do
      mock_response = [
        %{
          "path_with_namespace" => "test/project",
          "web_url" => "https://gitlab.com/test/project",
          "description" => nil,
          "namespace" => %{"name" => "Test"},
          "created_at" => "2020-01-01T00:00:00Z"
        }
      ]

      [result] = GitLab.response(mock_response)

      assert result.content == ""
      assert result.metadata == ""
    end
  end
end
