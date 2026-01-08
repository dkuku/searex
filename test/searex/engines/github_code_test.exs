defmodule Searex.Engines.GitHubCodeTest do
  use SearexCase, async: false

  alias Searex.Engines.GitHubCode
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = GitHubCode.about()

      assert about.website == "https://github.com"
      assert about.wikidata_id == "Q364"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = GitHubCode.config()

      assert config.paging == true
      assert config.categories == ["it", "code"]
      assert config.results_per_page == 30
      assert config.language_support == true
      assert config.max_page == 34
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert GitHubCode.tags() == ~w[it code github]
    end
  end

  describe "response/1" do
    test "parses GitHub Code Search API response correctly" do
      mock_response = %{
        "items" => [
          %{
            "name" => "engine.ex",
            "path" => "lib/searex/engine.ex",
            "html_url" => "https://github.com/test/searex/blob/main/lib/searex/engine.ex",
            "repository" => %{
              "full_name" => "test/searex",
              "owner" => %{"login" => "test"},
              "language" => "Elixir",
              "stargazers_count" => 100
            },
            "size" => 1024,
            "text_matches" => [
              %{
                "fragment" => "defmodule Searex.Engine do\n  @moduledoc \"\"\"\n  Defines the common interface"
              }
            ]
          }
        ]
      }

      [result] = GitHubCode.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "test/searex/engine.ex"
      assert result.url == "https://github.com/test/searex/blob/main/lib/searex/engine.ex"
      assert result.content =~ "defmodule Searex.Engine do"
      assert result.author == "test"
      assert result.engine == "github_code"
      assert result.metadata =~ "Language: Elixir"
      assert result.metadata =~ "⭐ 100"
      assert result.metadata =~ "Path: lib/searex/engine.ex"
      assert result.metadata =~ "Size: 1.0KB"
    end

    test "handles code without text matches" do
      mock_response = %{
        "items" => [
          %{
            "name" => "test.ex",
            "path" => "lib/test.ex",
            "html_url" => "https://github.com/test/repo/blob/main/lib/test.ex",
            "repository" => %{
              "full_name" => "test/repo",
              "owner" => %{"login" => "test"},
              "language" => nil,
              "stargazers_count" => 0
            },
            "size" => 512,
            "text_matches" => []
          }
        ]
      }

      [result] = GitHubCode.response(mock_response)

      assert result.content == ""
      assert result.metadata =~ "Path: lib/test.ex"
      assert result.metadata =~ "Size: 512B"
    end

    test "formats file sizes correctly" do
      test_cases = [
        {500, "500B"},
        {1536, "1.5KB"},
        {2_097_152, "2.0MB"},
        {1_073_741_824, "1.0GB"}
      ]

      for {size, expected} <- test_cases do
        mock_response = %{
          "items" => [
            %{
              "name" => "test.ex",
              "path" => "lib/test.ex",
              "html_url" => "https://github.com/test/repo/blob/main/lib/test.ex",
              "repository" => %{
                "full_name" => "test/repo",
                "owner" => %{"login" => "test"}
              },
              "size" => size,
              "text_matches" => []
            }
          ]
        }

        [result] = GitHubCode.response(mock_response)
        assert result.metadata =~ expected
      end
    end
  end
end
