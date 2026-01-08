# Searex

A metasearch engine library for Elixir, inspired by [SearXNG](https://github.com/searxng/searxng).

Searex provides a unified API for searching across **200+ search engines** with support for both static (compiled) and dynamic (YAML-configured) engines.

## Features

- **Multi-engine search**: Query 200+ search engines in parallel
- **Category filtering**: images, videos, news, it, science, files, etc.
- **Tag filtering**: Filter engines by tags like "code", "wiki", "social"
- **Dynamic engines**: Define engines in YAML without writing code
- **Result aggregation**: Merge and score results from multiple sources
- **Bang syntax**: Quick redirects like `!!g` for Google
- **URL cleaning**: Remove tracking parameters from URLs
- **Autocomplete**: Search suggestions from multiple backends

## Installation

```elixir
def deps do
  [
    {:searex, "~> 0.1.0"}
  ]
end
```

## Quick Start

```elixir
# Initialize at application startup (loads dynamic engines from settings.yml)
Searex.init()

# Search specific categories (recommended)
Searex.query("cats", categories: ["images"])

# Search specific engines by name
Searex.query("react", engines: ["github", "npm", "mdn"])

# Search by tags
Searex.query("linux", tags: ["it", "wiki"])

# Explicitly search all engines (use with caution)
Searex.query("elixir", scope: :all)

# Get full response with metadata (for APIs/AI agents)
Searex.query("machine learning", categories: ["science"], format: :full)
#=> %{
#     query: "machine learning",
#     results: [...],
#     engines_used: ["wikipedia", "arxiv", ...],
#     engines_failed: [],
#     timing_ms: 450
#   }
```

## API Reference

### Search Functions

```elixir
# Main search function - requires at least one filter
Searex.query(query, opts)

# Options (at least one filter required):
#   engines: ["github", "npm"]     - List of engine names
#   categories: ["images", "it"]   - Filter by categories
#   tags: ["code", "wiki"]         - Filter by tags
#   scope: :all                    - Explicitly search all engines
#   format: :results | :full       - Response format

# Without a filter, returns an error:
Searex.query("test")
#=> {:error, :scope_required, "Must specify engines, categories, tags, or scope: :all"}

# Search a single engine
Searex.search_engine("github", "elixir")
#=> {:ok, [%SearchResult{...}, ...]}

# Parse query with special syntax
Searex.search("!github elixir")        # Search only GitHub
Searex.search("!!g elixir")            # Redirect to Google
Searex.search(":de machine learning")  # German language preference
```

### Engine Discovery

```elixir
# List all engines
Searex.engines()
#=> [%EngineRef{name: "github", ...}, ...]

# Filter engines
Searex.engines(categories: ["images"])
Searex.engines(tags: ["it", "code"])
Searex.engines(source: :dynamic)  # Only YAML-defined engines

# Get specific engine
Searex.engine("github")
#=> {:ok, %EngineRef{name: "github", module: Searex.Engines.GitHub, ...}}

# List categories and tags
Searex.categories()
#=> ["general", "images", "videos", "news", "it", "science", ...]

Searex.tags()
#=> ["code", "wiki", "social", "packages", ...]
```

### Utility Functions

```elixir
# Remove tracking parameters from URLs
Searex.clean_url("http://example.com?utm_source=google")
#=> "http://example.com"

# Get autocomplete suggestions
Searex.suggest("elixir prog")
#=> {:ok, ["elixir programming", "elixir programming language", ...]}

# Bang syntax for redirects
Searex.get_bang_url("g elixir")
#=> {:ok, "https://www.google.com/search?q=elixir"}
```

## Categories

Standard categories (from SearXNG):

| Category | Description |
|----------|-------------|
| `general` | General web search |
| `images` | Image search |
| `videos` | Video search |
| `news` | News search |
| `music` | Music search |
| `it` | IT/Programming |
| `science` | Scientific papers |
| `files` | File search |
| `social media` | Social networks |
| `map` | Maps/locations |

## Dynamic Engines (settings.yml)

Define search engines in YAML without writing Elixir code:

```yaml
# priv/settings.yml
engines:
  - name: my_search
    engine: json_engine
    search_url: https://api.example.com/search?q={query}
    results_query: results
    url_query: url
    title_query: title
    content_query: description
    categories: [general]

  - name: my_html_search
    engine: xpath
    search_url: https://example.com/search?q={query}
    results_xpath: //div[@class="result"]
    url_xpath: .//a/@href
    title_xpath: .//h3
    content_xpath: .//p
    categories: [general]
```

Supported engine types:
- `json_engine` - For JSON APIs
- `xpath` / `html_engine` - For HTML scraping
- `xml_engine` - For XML/Atom feeds

## Disabled Engines Configuration

Engines can be disabled at runtime via `priv/disabled_engines.yml`:

```yaml
disabled_engines:
  - name: spotify
    reason: requires_api_key
  - name: google
    reason: bot_protection
  - name: gitea
    reason: requires_instance
```

Reasons for disabling:
- `requires_api_key` - Engine needs API key configuration
- `requires_instance` - Engine needs a self-hosted instance URL
- `bot_protection` - Site blocks automated requests
- `geo_restricted` - API only works from certain regions
- `domain_unreachable` - Site is down or domain changed
- `api_changed` - API format changed, needs update
- `javascript_required` - Site requires JavaScript rendering

### Runtime Management

```elixir
# Check if engine is disabled
Searex.DisabledEngines.disabled?("spotify")
#=> true

# Get reason
Searex.DisabledEngines.reason("spotify")
#=> "requires_api_key"

# Enable an engine at runtime
Searex.DisabledEngines.enable("spotify")

# Disable an engine at runtime
Searex.DisabledEngines.disable("my_engine", "custom_reason")
```

## For AI Agents

Use `format: :full` to get structured responses suitable for AI processing:

```elixir
result = Searex.query("what is elixir", format: :full)

%{
  query: "what is elixir",
  results: [
    %{
      title: "Elixir (programming language)",
      url: "https://en.wikipedia.org/wiki/Elixir_(programming_language)",
      content: "Elixir is a functional, concurrent...",
      engine: "wikipedia",
      score: 0.95
    },
    # ...
  ],
  engines_used: ["wikipedia", "github", "hex", ...],
  engines_failed: [],
  timing_ms: 450
}
```

## Testing

### Running Tests

```bash
# Run all tests
mix test

# Run unit tests only
mix test test/searex/

# Run integration tests (engine contract tests)
mix test test/integration/

# Run a specific engine test
mix test test/integration/engine_contract_test.exs --only engine:Searex.Engines.HackerNews
```

### Cassette System

Tests use a cassette system to record and replay HTTP interactions. This allows tests to run without making real HTTP requests.

#### How it works

1. **First run**: If no cassette exists, the test makes real HTTP requests and records them to `test/cassettes/<EngineName>/<query>.json`
2. **Subsequent runs**: Tests replay recorded responses from cassette files

#### Recording new cassettes

```bash
# Delete existing cassettes to re-record
rm -rf test/cassettes/HackerNews/

# Run the test - it will record new cassettes
mix test test/integration/engine_contract_test.exs --only engine:Searex.Engines.HackerNews
```

#### Resetting all cassettes

```bash
# Delete all cassettes (will re-record on next test run)
rm -rf test/cassettes/

# Run tests to record fresh cassettes
mix test test/integration/
```

#### Cassette behavior

- **Only successful responses (2xx)** are recorded
- **Failed requests** (4xx, 5xx, network errors) are not saved to cassettes
- Tests continue even if recording fails - they just won't have cached responses

### Engine Status

Engines can have different statuses in their `about()`:

- `:working` - Engine is fully functional
- `:broken` - Engine has known issues (API changes, auth required, etc.)
- `:beta` - Engine is experimental

Broken engines are automatically skipped in integration tests. To mark an engine as broken:

```elixir
def about do
  %Searex.About{
    website: "https://example.com",
    results: "JSON",
    status: :broken,
    skip_reason: "API requires authentication"
  }
end
```

Or add to `@known_broken` map in `test/integration/engine_contract_test.exs`:

```elixir
@known_broken %{
  Searex.Engines.MyEngine => "Reason for being broken"
}
```

### Fixing Broken Engines

When a test fails, it provides diagnostic information:

```
ENGINE FAILURE: MyEngine
══════════════════════════════════════════════════════════════

DIAGNOSTIC INFO:
─────────────────
Module: Searex.Engines.MyEngine
Website: https://example.com
Requires API Key: false

QUERY RESULTS:
─────────────────
Successes (but empty):
  - 'test': 0 results

Failures:
  - 'hello': request/1 failed: connection refused

SUGGESTED ACTIONS:
─────────────────
1. Check if the API endpoint has changed
2. Verify API key configuration if required
3. Test manually: engine.request("test") |> elem(1) |> Map.get(:body)
```

## Documentation

```bash
mix docs
```

Documentation can be found at <https://hexdocs.pm/searex>.

