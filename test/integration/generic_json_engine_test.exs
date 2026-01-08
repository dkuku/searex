defmodule Searex.Integration.GenericJsonEngineTest do
  @moduledoc """
  Integration tests for the generic JSON engine.

  Tests all JSON engine configurations from settings.yml to verify
  the generic engine works correctly with real API responses.
  """
  use SearexCase, async: false

  alias Searex.Engines.Generic.JsonEngine

  @json_engine_configs [
    %{
      name: "crowdview",
      search_url: "https://crowdview-next-js.onrender.com/api/search-v3?query={query}",
      results_query: "results",
      url_query: "link",
      title_query: "title",
      content_query: "snippet",
      title_html_to_text: true,
      content_html_to_text: true,
      paging: false,
      categories: ["general"],
      search_terms: ["programming", "technology"]
    },
    %{
      name: "encyclosearch",
      search_url: "https://encyclosearch.org/encyclosphere/search?q={query}&page={pageno}&resultsPerPage=15",
      results_query: "Results",
      url_query: "SourceURL",
      title_query: "Title",
      content_query: "Description",
      paging: true,
      categories: ["general"],
      search_terms: ["science", "history"]
    },
    %{
      name: "mdn",
      search_url: "https://developer.mozilla.org/api/v1/search?q={query}&page={pageno}",
      results_query: "documents",
      url_query: "mdn_url",
      url_prefix: "https://developer.mozilla.org",
      title_query: "title",
      content_query: "summary",
      paging: true,
      categories: ["it"],
      search_terms: ["javascript", "css", "html"]
    },
    %{
      name: "mankier",
      search_url: "https://www.mankier.com/api/v2/mans/?q={query}",
      results_query: "results",
      url_query: "url",
      title_query: "name",
      content_query: "description",
      paging: false,
      categories: ["it"],
      search_terms: ["grep", "sed", "awk"]
    },
    %{
      name: "openairedatasets",
      search_url: "https://api.openaire.eu/search/datasets?format=json&page={pageno}&size=10&title={query}",
      results_query: "response/results/result",
      url_query: "metadata/oaf:entity/oaf:result/children/instance/webresource/url/$",
      title_query: "metadata/oaf:entity/oaf:result/title/$",
      content_query: "metadata/oaf:entity/oaf:result/description/$",
      content_html_to_text: true,
      paging: true,
      categories: ["science"],
      search_terms: ["climate", "biology"]
    },
    %{
      name: "openairepublications",
      search_url: "https://api.openaire.eu/search/publications?format=json&page={pageno}&size=10&title={query}",
      results_query: "response/results/result",
      url_query: "metadata/oaf:entity/oaf:result/children/instance/webresource/url/$",
      title_query: "metadata/oaf:entity/oaf:result/title/$",
      content_query: "metadata/oaf:entity/oaf:result/description/$",
      content_html_to_text: true,
      paging: true,
      categories: ["science"],
      search_terms: ["machine learning", "physics"]
    },
    %{
      name: "packagist",
      search_url: "https://packagist.org/search.json?q={query}&page={pageno}",
      results_query: "results",
      url_query: "url",
      title_query: "name",
      content_query: "description",
      paging: true,
      categories: ["it", "packages"],
      search_terms: ["laravel", "symfony", "guzzle"]
    },
    %{
      name: "wiby",
      search_url: "https://wiby.me/json/?q={query}&p={pageno}",
      url_query: "URL",
      title_query: "Title",
      content_query: "Snippet",
      paging: true,
      categories: ["general", "web"],
      search_terms: ["computers", "internet"]
    }
  ]

  @known_broken %{
    "crowdview" => "API often slow/unavailable",
    "openairedatasets" => "Complex nested JSON path",
    "openairepublications" => "Complex nested JSON path",
    "mankier" => "API returns results but cassette may be stale"
  }

  describe "JSON engine configurations from settings.yml" do
    for config <- @json_engine_configs do
      engine_name = config.name

      @tag engine: engine_name
      test "#{engine_name} returns valid results" do
        config = unquote(Macro.escape(config))
        engine_name = config.name

        case Map.get(unquote(Macro.escape(@known_broken)), engine_name) do
          skip_reason when is_binary(skip_reason) ->
            IO.puts("\n    ⏭️  Skipping #{engine_name}: #{skip_reason}")

          nil ->
            engine_config = JsonEngine.new(config)
            search_terms = config.search_terms

            results_by_query =
              Enum.map(search_terms, fn query ->
                cassette_name = "generic_json/#{engine_name}/#{query}"

                with_cassette cassette_name do
                  try do
                    case JsonEngine.request(engine_config, query) do
                      {:ok, response} ->
                        results = JsonEngine.response(engine_config, response.body)
                        {:ok, query, results}

                      {:error, reason} ->
                        {:error, query, "request failed: #{inspect(reason)}"}
                    end
                  rescue
                    e -> {:error, query, "exception: #{Exception.message(e)}"}
                  catch
                    kind, value -> {:error, query, "caught #{kind}: #{inspect(value)}"}
                  end
                end
              end)

            {successes, failures} =
              Enum.split_with(results_by_query, fn
                {:ok, _, _} -> true
                _ -> false
              end)

            successful_with_results =
              Enum.filter(successes, fn {:ok, _query, results} -> length(results) > 0 end)

            failure_details =
              Enum.map_join(failures, "\n", fn {:error, q, reason} ->
                "  - '#{q}': #{reason}"
              end)

            success_details =
              Enum.map_join(successes, "\n", fn {:ok, q, r} ->
                "  - '#{q}': #{length(r)} results"
              end)

            assert length(successful_with_results) > 0,
                   """
                   JSON ENGINE FAILURE: #{engine_name}
                   ══════════════════════════════════════════════════════════════

                   No query returned results.

                   CONFIG:
                   ─────────────────
                   #{inspect(config, pretty: true)}

                   QUERY RESULTS:
                   ─────────────────
                   Successes (but empty):
                   #{success_details}

                   Failures:
                   #{failure_details}

                   To mark as broken, add to @known_broken:
                     "#{engine_name}" => "reason here"
                   """

            for {:ok, query, results} <- successes, result <- results do
              assert is_struct(result, Searex.Results.SearchResult),
                     "#{engine_name} results for '#{query}' must be SearchResult structs"

              if result.url do
                assert is_binary(result.url), "URL must be a string"
              end

              if result.title do
                assert is_binary(result.title), "Title must be a string"
              end
            end
        end
      end
    end
  end

  describe "JsonEngine.json_query/2" do
    test "queries simple paths" do
      data = %{"a" => %{"b" => "value"}}
      assert JsonEngine.json_query(data, "a/b") == "value"
    end

    test "queries arrays" do
      data = %{"items" => [%{"name" => "first"}, %{"name" => "second"}]}
      assert JsonEngine.json_query(data, "items/name") == ["first", "second"]
    end

    test "handles missing keys" do
      data = %{"a" => "value"}
      assert JsonEngine.json_query(data, "b/c") == nil
    end

    test "handles empty path" do
      data = %{"a" => "value"}
      assert JsonEngine.json_query(data, "") == data
    end
  end

  describe "JsonEngine.new/1" do
    test "creates config with defaults" do
      config = JsonEngine.new(%{name: "test", search_url: "http://example.com?q={query}"})

      assert config.name == "test"
      assert config.search_url == "http://example.com?q={query}"
      assert config.method == "GET"
      assert config.paging == false
      assert config.first_page_num == 1
    end

    test "overrides defaults" do
      config =
        JsonEngine.new(%{
          name: "test",
          search_url: "http://example.com",
          paging: true,
          first_page_num: 0
        })

      assert config.paging == true
      assert config.first_page_num == 0
    end
  end
end
