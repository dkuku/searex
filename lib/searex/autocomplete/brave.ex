defmodule Searex.Autocomplete.Brave do
  @moduledoc """
  Brave autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, _locale, timeout) do
    url = "https://search.brave.com/api/suggest?" <> URI.encode_query(q: query)

    case Http.get(url, timeout: timeout, headers: [{"cookie", "country=all"}]) do
      {:ok, %{body: [_, suggestions | _]}} when is_list(suggestions) ->
        {:ok, suggestions}

      {:ok, %{body: _}} ->
        {:ok, []}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
