defmodule Searex.Integration.GenericXpathEngineTest do
  @moduledoc """
  Integration tests for the generic XPath/HTML engine.

  Tests XPath engine configurations from settings.yml to verify
  the generic engine works correctly with real HTML responses.
  """
  use SearexCase, async: false

  alias Searex.Engines.Generic.XpathEngine

  @xpath_engine_configs [
    %{
      name: "hoogle",
      search_url: "https://hoogle.haskell.org/?hoogle={query}",
      results_xpath: "//div[@class=\"result\"]",
      title_xpath: ".//div[@class=\"ans\"]//a",
      url_xpath: ".//div[@class=\"ans\"]//a/@href",
      content_xpath: ".//div[@class=\"from\"]",
      paging: false,
      categories: ["it", "packages"],
      search_terms: ["map", "filter", "fold"]
    },
    %{
      name: "lobsters",
      search_url: "https://lobste.rs/search?q={query}&what=stories&order=relevance",
      results_xpath: "//li[contains(@class, \"story\")]",
      url_xpath: ".//a[@class=\"u-url\"]/@href",
      title_xpath: ".//a[@class=\"u-url\"]",
      content_xpath: ".//a[@class=\"domain\"]",
      paging: false,
      categories: ["it"],
      search_terms: ["rust", "golang", "elixir"]
    },
    %{
      name: "etymonline",
      search_url: "https://etymonline.com/search?page={pageno}&q={query}",
      url_xpath: "//a[contains(@class, \"word__name--\")]/@href",
      title_xpath: "//a[contains(@class, \"word__name--\")]",
      content_xpath: "//section[contains(@class, \"word__defination\")]",
      paging: true,
      first_page_num: 1,
      categories: ["dictionaries"],
      search_terms: ["computer", "algorithm", "program"]
    },
    %{
      name: "rubygems",
      search_url: "https://rubygems.org/search?page={pageno}&query={query}",
      results_xpath: "//a[@class=\"gems__gem\"]",
      url_xpath: "./@href",
      title_xpath: ".//h2[@class=\"gems__gem__name\"]",
      content_xpath: ".//p[@class=\"gems__gem__desc\"]",
      paging: true,
      first_page_num: 1,
      categories: ["it", "packages"],
      search_terms: ["rails", "sinatra", "rspec"]
    },
    %{
      name: "pub_dev",
      search_url: "https://pub.dev/packages?q={query}&page={pageno}",
      results_xpath: "//div[contains(@class, \"packages-item\")]",
      url_xpath: ".//h3/a/@href",
      title_xpath: ".//h3/a",
      content_xpath: ".//p[contains(@class, \"packages-description\")]",
      paging: true,
      first_page_num: 1,
      categories: ["it", "packages"],
      search_terms: ["flutter", "http", "json"]
    }
  ]

  @known_broken %{
    "etymonline" => "Bot protection",
    "rubygems" => "HTML structure changed",
    "pub_dev" => "HTML structure changed"
  }

  describe "XPath engine configurations from settings.yml" do
    for config <- @xpath_engine_configs do
      engine_name = config.name

      @tag engine: engine_name
      test "#{engine_name} returns valid results" do
        config = unquote(Macro.escape(config))
        engine_name = config.name

        case Map.get(unquote(Macro.escape(@known_broken)), engine_name) do
          skip_reason when is_binary(skip_reason) ->
            IO.puts("\n    ⏭️  Skipping #{engine_name}: #{skip_reason}")

          nil ->
            engine_config = XpathEngine.new(config)
            search_terms = config.search_terms

            results_by_query =
              Enum.map(search_terms, fn query ->
                cassette_name = "generic_xpath/#{engine_name}/#{query}"

                with_cassette cassette_name do
                  try do
                    case XpathEngine.request(engine_config, query) do
                      {:ok, response} ->
                        results = XpathEngine.response(engine_config, response.body)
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
                   XPATH ENGINE FAILURE: #{engine_name}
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

  describe "XpathEngine.xpath_select/2" do
    test "selects elements with class" do
      html = ~s(<div class="result"><a href="/test">Title</a></div>)
      {:ok, doc} = Floki.parse_document(html)

      results = XpathEngine.xpath_select(doc, "//div[@class=\"result\"]")
      assert length(results) == 1
    end

    test "selects elements with contains" do
      html = "<div class=\"result-item active\"><span>Content</span></div>"
      {:ok, doc} = Floki.parse_document(html)

      results = XpathEngine.xpath_select(doc, "//div[contains(@class, \"result\")]")
      assert length(results) == 1
    end

    test "handles relative xpath" do
      html = ~s(<div class="result"><a class="link" href="/test">Title</a></div>)
      {:ok, doc} = Floki.parse_document(html)

      [container] = Floki.find(doc, ".result")
      results = XpathEngine.xpath_select(container, ".//a[@class=\"link\"]")
      assert length(results) == 1
    end

    test "returns empty list for nil xpath" do
      html = "<div>test</div>"
      {:ok, doc} = Floki.parse_document(html)

      assert XpathEngine.xpath_select(doc, nil) == []
      assert XpathEngine.xpath_select(doc, "") == []
    end
  end

  describe "XpathEngine.new/1" do
    test "creates config with defaults" do
      config = XpathEngine.new(%{name: "test", search_url: "http://example.com?q={query}"})

      assert config.name == "test"
      assert config.search_url == "http://example.com?q={query}"
      assert config.method == "GET"
      assert config.paging == false
      assert config.first_page_num == 1
    end

    test "overrides defaults" do
      config =
        XpathEngine.new(%{
          name: "test",
          search_url: "http://example.com",
          paging: true,
          first_page_num: 0
        })

      assert config.paging == true
      assert config.first_page_num == 0
    end
  end

  describe "XpathEngine.response/2" do
    test "extracts results from grouped HTML" do
      config =
        XpathEngine.new(%{
          name: "test",
          search_url: "http://example.com",
          results_xpath: "//div[@class=\"result\"]",
          url_xpath: ".//a/@href",
          title_xpath: ".//a",
          content_xpath: ".//p"
        })

      html = """
      <html>
        <body>
          <div class="result">
            <a href="http://example.com/1">Title 1</a>
            <p>Content 1</p>
          </div>
          <div class="result">
            <a href="http://example.com/2">Title 2</a>
            <p>Content 2</p>
          </div>
        </body>
      </html>
      """

      results = XpathEngine.response(config, html)

      assert length(results) == 2
      assert Enum.at(results, 0).title == "Title 1"
      assert Enum.at(results, 0).url == "http://example.com/1"
      assert Enum.at(results, 1).title == "Title 2"
    end

    test "handles missing content gracefully" do
      config =
        XpathEngine.new(%{
          name: "test",
          search_url: "http://example.com",
          results_xpath: "//div[@class=\"result\"]",
          url_xpath: ".//a/@href",
          title_xpath: ".//a",
          content_xpath: ".//p"
        })

      html = """
      <div class="result">
        <a href="http://example.com/1">Title 1</a>
      </div>
      """

      results = XpathEngine.response(config, html)

      assert length(results) == 1
      assert Enum.at(results, 0).content == ""
    end
  end
end
