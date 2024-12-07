defmodule Searex.ExternalBangsTest do
  use ExUnit.Case, async: true

  doctest Searex.ExternalBangs
  alias Searex.ExternalBangs

  @leaf_key <<16>>
  @definition_separator <<1>>
  @query_placeholder <<2>>

  @test_db %{
    "trie" => %{
      "exam" => %{
        "ple" => "//example.com/" <> @query_placeholder <> @definition_separator <> "0",
        @leaf_key => "//wikipedia.org/wiki/" <> @query_placeholder <> @definition_separator <> "0"
      },
      "sea" => %{
        @leaf_key => "sea" <> @query_placeholder <> @definition_separator <> "0",
        "rch" => %{
          @leaf_key => "search" <> @query_placeholder <> @definition_separator <> "0",
          "ing" => "searching" <> @query_placeholder <> @definition_separator <> "0"
        },
        "s" => %{
          "on" => "season" <> @query_placeholder <> @definition_separator <> "0",
          "capes" => "seascape" <> @query_placeholder <> @definition_separator <> "0"
        }
      },
      "error" => ["error in external_bangs.json"]
    }
  }

  describe "get_node/2" do
    @simple_db %{
      "trie" => %{
        "exam" => %{
          "ple" => "test",
          @leaf_key => "not used"
        }
      }
    }

    test "found" do
      {node, before, next} = ExternalBangs.get_node(@simple_db, "example")
      assert before == "example"
      assert node == "test"
      assert next == ""
    end

    test "get_partial" do
      {node, before, next} = ExternalBangs.get_node(@simple_db, "examp")
      assert node == @simple_db["trie"]["exam"]
      assert before == "exam"
      assert next == "p"
    end

    test "not_found" do
      {node, before, next} = ExternalBangs.get_node(@simple_db, "examples")
      assert node == "test"
      assert before == "example"
      assert next == "s"
    end
  end

  describe "resolve_bang_definition/2" do
    test "https" do
      {url, rank} =
        ExternalBangs.resolve_bang_definition(
          "//example.com/" <> @query_placeholder <> @definition_separator <> "42",
          "query"
        )

      assert url == "https://example.com/query"
      assert rank == 42
    end

    test "http" do
      {url, rank} =
        ExternalBangs.resolve_bang_definition(
          "http://example.com/" <> @query_placeholder <> @definition_separator <> "0",
          "text"
        )

      assert url == "http://example.com/text"
      assert rank == 0
    end
  end

  describe "get_bang_definition_and_autocomplete/2" do
    test "found" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("exam", @test_db)

      assert bang_definition == @test_db["trie"]["exam"][@leaf_key]
      assert new_autocomplete == ["example"]
    end

    test "found_optimized" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("example", @test_db)

      assert bang_definition == @test_db["trie"]["exam"]["ple"]
      assert new_autocomplete == []
    end

    test "partial" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("examp", @test_db)

      assert is_nil(bang_definition)
      assert new_autocomplete == ["example"]
    end

    test "partial2" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("sea", @test_db)

      assert bang_definition == @test_db["trie"]["sea"][@leaf_key]
      assert new_autocomplete == ["search", "searching", "seascapes", "season"]
    end

    test "error" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("error", @test_db)

      assert is_nil(bang_definition)
      assert new_autocomplete == []
    end

    test "actual_data" do
      {bang_definition, new_autocomplete} =
        ExternalBangs.get_bang_definition_and_autocomplete("duckduckgo")

      assert String.starts_with?(bang_definition, "//duckduckgo.com/?q=")
      assert new_autocomplete == []
    end
  end

  describe "get_bang_url/2" do
    test "no_external_bang_query" do
      search_query = %{
        bang: nil,
        query: "test"
      }

      result = ExternalBangs.get_bang_url(search_query)
      assert is_nil(result)
    end

    test "get_bang_url" do
      search_query = %{
        bang: "example",
        query: "test"
      }

      url = ExternalBangs.get_bang_url(search_query, @test_db)
      assert url == "https://example.com/test"
    end

    test "actual_data" do
      search_query = %{
        bang: "g",
        query: "test"
      }

      google_url = ExternalBangs.get_bang_url(search_query)
      assert google_url == "https://www.google.com/search?q=test"
    end
  end
end
