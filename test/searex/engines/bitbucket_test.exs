defmodule Searex.Engines.BitbucketTest do
  use SearexCase, async: false

  alias Searex.Engines.Bitbucket
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "response/1" do
    test "parses Bitbucket API response correctly" do
      mock_response = %{
        "values" => [
          %{
            "full_name" => "atlassian/elixir-test",
            "links" => %{"html" => %{"href" => "https://bitbucket.org/atlassian/elixir-test"}},
            "description" => "Test Elixir repository",
            "owner" => %{"display_name" => "Atlassian"},
            "created_on" => "2020-01-01T00:00:00+00:00",
            "updated_on" => "2023-06-15T10:30:00+00:00",
            "language" => "Elixir",
            "size" => 2_048_576,
            "is_private" => false,
            "has_issues" => true,
            "has_wiki" => true
          }
        ]
      }

      [result] = Bitbucket.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "atlassian/elixir-test"
      assert result.url == "https://bitbucket.org/atlassian/elixir-test"
      assert result.content == "Test Elixir repository"
      assert result.author == "Atlassian"
      assert result.engine == "bitbucket"
      assert result.metadata =~ "Language: Elixir"
      assert result.metadata =~ "Size: 2.0MB"
      assert result.metadata =~ "🌐 Public"
      assert result.metadata =~ "🐛 Issues enabled"
      assert result.metadata =~ "📖 Wiki enabled"
      assert result.metadata =~ "Updated: 2023-06-15"
    end

    test "handles private repositories" do
      mock_response = %{
        "values" => [
          %{
            "full_name" => "user/private-repo",
            "links" => %{"html" => %{"href" => "https://bitbucket.org/user/private-repo"}},
            "description" => "Private repository",
            "owner" => %{"display_name" => "User"},
            "created_on" => "2020-01-01T00:00:00+00:00",
            "is_private" => true,
            "has_issues" => false,
            "has_wiki" => false
          }
        ]
      }

      [result] = Bitbucket.response(mock_response)

      assert result.metadata =~ "🔒 Private"
      refute result.metadata =~ "Issues enabled"
      refute result.metadata =~ "Wiki enabled"
    end

    test "handles repositories without optional fields" do
      mock_response = %{
        "values" => [
          %{
            "full_name" => "minimal/repo",
            "links" => %{"html" => %{"href" => "https://bitbucket.org/minimal/repo"}},
            "description" => nil,
            "owner" => %{"display_name" => "Minimal"},
            "created_on" => "2020-01-01T00:00:00+00:00",
            "is_private" => false
          }
        ]
      }

      [result] = Bitbucket.response(mock_response)

      assert result.content == ""
      assert result.metadata == "🌐 Public"
    end

    test "formats file sizes correctly" do
      test_cases = [
        {500, "500B"},
        {1536, "1.5KB"},
        {2_097_152, "2.0MB"},
        {1_073_741_824, "1.0GB"},
        {"invalid", "unknown"},
        {nil, "unknown"}
      ]

      for {size, expected} <- test_cases do
        mock_response = %{
          "values" => [
            %{
              "full_name" => "test/repo",
              "links" => %{"html" => %{"href" => "https://bitbucket.org/test/repo"}},
              "description" => "Test",
              "owner" => %{"display_name" => "Test"},
              "created_on" => "2020-01-01T00:00:00+00:00",
              "is_private" => false,
              "size" => size
            }
          ]
        }

        [result] = Bitbucket.response(mock_response)

        if is_integer(size) and size > 0 do
          assert result.metadata =~ "Size: #{expected}"
        else
          refute result.metadata =~ "Size:"
        end
      end
    end

    test "handles invalid updated_on dates" do
      mock_response = %{
        "values" => [
          %{
            "full_name" => "test/repo",
            "links" => %{"html" => %{"href" => "https://bitbucket.org/test/repo"}},
            "description" => "Test",
            "owner" => %{"display_name" => "Test"},
            "created_on" => "2020-01-01T00:00:00+00:00",
            "updated_on" => "invalid-date",
            "is_private" => false
          }
        ]
      }

      [result] = Bitbucket.response(mock_response)

      refute result.metadata =~ "Updated:"
    end
  end
end
