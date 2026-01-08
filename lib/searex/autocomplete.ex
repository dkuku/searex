defmodule Searex.Autocomplete do
  @moduledoc """
  Search autocomplete/suggestions from multiple backends.

  Supports multiple autocomplete providers:
  - Google
  - DuckDuckGo
  - Wikipedia
  - Brave
  - Qwant
  - Startpage
  """

  alias Searex.Autocomplete.Brave
  alias Searex.Autocomplete.DuckDuckGo
  alias Searex.Autocomplete.Google
  alias Searex.Autocomplete.Qwant
  alias Searex.Autocomplete.Startpage
  alias Searex.Autocomplete.Wikipedia

  @type backend :: :google | :duckduckgo | :wikipedia | :brave | :qwant | :startpage

  @default_backend :duckduckgo
  @default_timeout 5_000

  @backend_modules %{
    google: Google,
    duckduckgo: DuckDuckGo,
    wikipedia: Wikipedia,
    brave: Brave,
    qwant: Qwant,
    startpage: Startpage
  }

  def suggest(query, opts \\ []) do
    backend = Keyword.get(opts, :backend, @default_backend)
    locale = Keyword.get(opts, :locale, "en")
    timeout = Keyword.get(opts, :timeout, @default_timeout)

    case get_suggestions(backend, query, locale, timeout) do
      {:ok, suggestions} -> {:ok, suggestions}
      {:error, _} = error -> error
    end
  end

  def backends, do: Map.keys(@backend_modules)

  defp get_suggestions(backend, query, locale, timeout)
       when is_atom(backend) and backend in [:google, :duckduckgo, :wikipedia, :brave, :qwant, :startpage] do
    module = Map.fetch!(@backend_modules, backend)
    module.suggest(query, locale, timeout)
  end

  defp get_suggestions(_, _query, _locale, _timeout), do: {:error, :invalid_backend}
end
