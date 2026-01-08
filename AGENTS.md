# AGENTS.md - Searex Development Guide

This file provides guidelines for AI agents working on the Searex Elixir project.

## Build & Test Commands

```bash
# Run all tests
mix test

# Run a single test file
mix test test/searex_test.exs

# Run a specific test by line number
mix test test/searex_test.exs:10

# Run tests with verbose output
mix test --trace

# Run doctests
mix doctest lib/searex.ex

# Compile the project
mix compile

# Run the formatter on all files
mix format

# Run the linter (Styler)
mix styler

# Install dependencies
mix deps.get

# Run iex with the project loaded
iex -S mix

# Run with specific VCR mode for tests
VCR_MODE=record mix test
```

## Code Style Guidelines

### Formatting
- Uses **Styler** as the primary formatter (configured in `.formatter.exs`)
- Run `mix format` before committing
- All `.ex` and `.exs` files are formatted

### Naming Conventions
- **Modules**: PascalCase (e.g., `Searex.Search`, `ExternalBangs`)
- **Functions**: snake_case (e.g., `clean_url`, `get_bang_url`)
- **Variables**: snake_case (e.g., `search_query`, `cache_path`)
- **Constants**: SCREAMING_SNAKE_CASE (e.g., `@default_timeout`)
- **Test modules**: `*Test` suffix (e.g., `SearexTest`)
- **Test files**: `*_test.exs` naming convention

### Imports & Aliases
- Prefer explicit imports over wildcard imports
- Use `alias` for short module names when used frequently
- Group imports:stdlib imports first, then external deps, then local modules

### Typespecs
- Use `@spec` for public function type signatures
- Common types: `String.t()`, `list(map())`, `{:ok, T} | {:error, E}`
- Use `@typedoc` and `@type` for complex custom types

### Documentation
- Use `@moduledoc` for module documentation
- Use `@doc` for public function documentation
- Include `@param` and `@examples` sections where helpful
- Write doctests in examples for important functions

### Error Handling
- Prefer `{:ok, T} | {:error, E}` return tuples over exceptions
- Use `with` for pipelines with multiple transformations
- Use pattern matching in else clauses of `with`

### Project Structure
```
lib/
  searex.ex           # Main module
  searex/
    search.ex         # Search orchestration
    engine.ex         # Engine behavior
    engines/          # Engine implementations
    external_bangs.ex # Bang syntax support
    tracker_url_remover.ex
    user_agent.ex
test/
  searex_test.exs     # Doctests
  searex/
    *_test.exs        # Unit tests
  support/            # Test helpers
```

### Key Dependencies
- `req` - HTTP client
- `floki` - HTML parsing
- `jason` - JSON encoding/decoding
- `plug` - Composible web plugs

### Testing Patterns
- Use `SearexCase` for unit tests
- Use `doctest` for documenting and testing examples
- ExVCR for recording HTTP interactions
- AssertValue for property-based testing

### Configuration
- Uses Elixir 1.17+
- Configuration in `config/` directory
- Environment-specific paths via `elixirc_paths/1`
