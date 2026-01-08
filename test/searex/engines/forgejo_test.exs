defmodule Searex.Engines.ForgejoTest do
  use SearexCase, async: false

  alias Searex.Engines.Forgejo
  alias Searex.Results.SearchResult

  @moduletag :integration

  describe "about/0" do
    test "returns engine information" do
      about = Forgejo.about()

      assert about.website == "https://forgejo.org"
      assert about.wikidata_id == "Q115214267"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns engine configuration" do
      config = Forgejo.config()

      assert config.paging == true
      assert config.categories == ["it", "repositories"]
      assert config.results_per_page == 30
      assert config.max_page == 50
    end
  end

  describe "tags/0" do
    test "returns correct tags" do
      assert Forgejo.tags() == ~w[it repositories forgejo]
    end
  end

  describe "request/2" do
    test "makes successful request to default Forgejo instance (Codeberg)" do
      with_cassette "forgejo_default_searex" do
        {:ok, response} = Forgejo.request("searex")

        assert response.status == 200
        assert is_map(response.body)
        assert Map.has_key?(response.body, "data")
      end
    end

    # Skipped: requires external instance and makes real HTTP requests
    # test "supports custom instance parameter" do
    #   with_cassette "forgejo_custom_instance" do
    #     {:ok, response} = Forgejo.request("test", %{"instance" => "https://git.example.com"})
    #     assert is_tuple(response)
    #   end
    # end

    test "handles pagination parameters" do
      with_cassette "forgejo_searex_page2" do
        {:ok, response} = Forgejo.request("searex", %{"pageno" => 2})

        assert response.status == 200
        assert is_map(response.body)
      end
    end
  end

  describe "response/1" do
    test "parses Forgejo API response correctly" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "forgejo/forgejo",
            "html_url" => "https://codeberg.org/forgejo/forgejo",
            "description" => "Beyond coding. We forge.",
            "owner" => %{"login" => "forgejo"},
            "created_at" => "2022-12-28T15:00:00Z",
            "language" => "Go",
            "stars_count" => 4500,
            "forks_count" => 350,
            "open_issues_count" => 120,
            "private" => false,
            "default_branch" => "forgejo"
          }
        ]
      }

      [result] = Forgejo.response(mock_response)

      assert %SearchResult{} = result
      assert result.title == "forgejo/forgejo"
      assert result.url == "https://codeberg.org/forgejo/forgejo"
      assert result.content == "Beyond coding. We forge."
      assert result.author == "forgejo"
      assert result.engine == "forgejo"
      assert result.metadata =~ "Language: Go"
      assert result.metadata =~ "⭐ 4500"
      assert result.metadata =~ "🍴 350"
      assert result.metadata =~ "🐛 120"
      assert result.metadata =~ "🌐 Public"
      assert result.metadata =~ "Branch: forgejo"
      assert result.metadata =~ "Instance: codeberg.org"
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

      [result] = Forgejo.response(mock_response)

      assert result.metadata =~ "Instance: git.example.com"
    end

    test "handles repositories without instance information" do
      mock_response = %{
        "data" => [
          %{
            "full_name" => "user/project",
            "html_url" => nil,
            "description" => "Test project",
            "owner" => %{"login" => "user"},
            "created_at" => "2020-01-01T00:00:00Z",
            "private" => false
          }
        ]
      }

      [result] = Forgejo.response(mock_response)

      refute result.metadata =~ "Instance:"
    end
  end
end
