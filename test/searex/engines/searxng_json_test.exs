defmodule Searex.Engines.SearxngJsonTest do
  use SearexCase, async: false

  alias Searex.Engines.SearxngJson
  alias Searex.Results.SearchResult

  describe "response/1" do
    test "parses searxng JSON response correctly" do
      mock_response = %{
        "results" => [
          %{
            "title" => "Elixir Programming Language",
            "url" => "https://elixir-lang.org",
            "content" => "Elixir is a dynamic, functional language"
          },
          %{
            "title" => "Phoenix Framework",
            "url" => "https://www.phoenixframework.org",
            "content" => "The Phoenix Framework for web applications"
          }
        ]
      }

      results = SearxngJson.response(mock_response)

      assert is_list(results)
      assert length(results) == 2

      first = Enum.at(results, 0)
      assert %SearchResult{} = first
      assert first.title == "Elixir Programming Language"
      assert first.url == "https://elixir-lang.org"
      assert first.engine == "searxng"

      second = Enum.at(results, 1)
      assert second.title == "Phoenix Framework"
      assert second.url == "https://www.phoenixframework.org"
    end

    test "handles empty response" do
      assert SearxngJson.response(%{"results" => []}) == []
    end
  end
end
