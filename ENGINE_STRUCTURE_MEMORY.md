# Engine Structure and Testing Pattern Memory

This document serves as a reference for implementing search engines and their tests in the Searex project.

## Engine Implementation Pattern

### File Structure
```
lib/searex/engines/
├── engine_name.ex           # Main engine implementation
test/searex/engines/
├── engine_name_test.exs     # Comprehensive test suite
engines_python/
├── engine_name.py           # Python engine implementation
fixture/vcr_cassettes/
├── engine_name_*.json       # VCR cassettes for real API responses
```

### Engine Implementation Template

```elixir
defmodule Searex.Engines.Packages.Hex do
  @moduledoc """
  Hex search engine
  """

  @behaviour Searex.Engine

  alias Searex.Results.Package

  @impl true
  def about do
    %Searex.About{
      website: "https://hex.pm",
      wikidata_id: "Q17000326",
      official_api_documentation: "https://hex.pm/docs/api",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["packages", "elixir"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[it packages elixir hex]
  @uri URI.parse("https://hex.pm/api/packages/")
  def query(query, _params) do
    URI.encode_query(search: query)
  end

  @impl true
  def request(query, params \\ []) do
    @uri
    |> Map.put(:query, query(query, params))
    |> Req.get()
  end

  @impl true
  def response(body) do
    Enum.map(body, fn p ->
      meta = Map.get(p, "meta", %{})

      %Package{
        name: p["name"],
        url: p["html_url"],
        description: meta["description"],
        licenses: meta["licenses"] || [],
        maintainers: meta["maintainers"] || [],
        version: p["latest_version"],
        published: p["updated_at"],
        links: [docs: p["docs_html_url"]] ++ Enum.to_list(meta["links"] || [])
      }
    end)
  end
end
```

## Test Implementation Pattern

### Test File Template

```elixir
defmodule Searex.Engines.HexTest do
  use SearexCase, async: true
  use ExVCR.Mock, adapter: ExVCR.Adapter.Finch

  import AssertValue

  alias Searex.Engines.Packages.Hex

  setup_all do
    Finch.start_link(name: Hex)

    :ok
  end

  test "works" do
    use_cassette "hex_ecto" do
      data =
        "ecto"
        |> Hex.request()
        |> then(fn {:ok, response} -> response.body end)
        |> Hex.response()
        |> Enum.find(&(&1.name == "ecto"))

      assert_value(
        data == %Searex.Results.Package{
          name: "ecto",
          description: "A toolkit for data mapping and language integrated query for Elixir",
          links: [
            {:docs, "https://hexdocs.pm/ecto/"},
            {"GitHub", "https://github.com/elixir-ecto/ecto"}
          ],
          url: "https://hex.pm/packages/ecto",
          licenses: ["Apache-2.0"],
          maintainers: [],
          version: "3.12.5",
          published: "2024-11-28T19:19:55.129439Z",
          keywords: nil,
          repository: nil
        }
      )
    end
  end
end
```

## VCR Testing Pattern

### Key Principles
**Never update the cassette files manually**: Always use `rm fixture/vcr_cassettes/engine_name* && mix test` command to record new cassettes
**Use Real API Responses**: Never create mock data - always use actual API responses via Req call
**ALWAYS Remove Old Cassettes First**: **CRITICAL** - You MUST remove old cassettes before recording new ones
**Test Content**: Tests are recorded so you can test using real data
**Handle Edge Cases**: Test empty responses by searching for non-existent words

### VCR Cassette Management

**⚠️ CRITICAL: Always remove the old cassette first!**

```bash
# Step 1: ALWAYS remove old cassette first
rm fixture/vcr_cassettes/engine_name_test.json

# Step 2: Record new cassette with real data
mix test test/searex/engines/engine_name_test.exs:line_number
```

**Why this matters**: VCR will not overwrite existing cassettes. If you don't remove the old one, you'll keep using stale/incorrect data!

### VCR Usage in Tests
```elixir
# Use cassette with same name across related tests
use_cassette "engine_name_query" do
  # Make request and test real response structure
  case Engine.request("query", %{}) do
    {:ok, response} ->
      assert response.status == 200
      results = Engine.response(response.body)
      # Test structure of real data
    {:error, reason} ->
      flunk("Request failed: #{inspect(reason)}")
  end
end
```

## Engine Progress Tracking

Update the completed engines in `lib/searex/engines/todo.md`:
```
[x] engine_name line_count
```

## Common Libraries Used

- **Req**: HTTP client for API requests
- **Jason**: JSON encoding/decoding
- **Floki**: HTML parsing for web scraping engines
- **ExVCR**: HTTP request mocking for tests
- **URI**: URL encoding and manipulation

## Engine Categories

Based on complexity (line count from todo.md):
- Simple engines: 400-600 LOC (dummy, basic APIs)
- Medium engines: 600-1500 LOC (most search engines)
- Complex engines: 1500+ LOC (advanced search features)

## Important Notes

1. **Always implement all 5 callbacks**: `tags/0`, `about/0`, `config/0`, `request/2`, `response/1`
2. **Error handling**: Always handle API failures gracefully
3. **Date parsing**: Handle various date formats, return `nil` for invalid dates
4. **URL encoding**: Always encode query parameters
5. **Real data testing**: Use VCR with real API responses, never mock data
6. **Type safety**: Test field types, handle `nil` values appropriately
