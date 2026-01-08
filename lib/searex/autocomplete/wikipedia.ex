defmodule Searex.Autocomplete.Wikipedia do
  @moduledoc """
  Wikipedia autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, locale, timeout) do
    lang = locale |> String.split("-") |> List.first()
    wiki_host = "#{lang}.wikipedia.org"

    url =
      "https://#{wiki_host}/w/api.php?" <>
        URI.encode_query(
          action: "opensearch",
          format: "json",
          formatversion: "2",
          search: query,
          namespace: "0",
          limit: "10"
        )

    case Http.get(url, timeout: timeout) do
      {:ok, %{body: [_, suggestions | _]}} when is_list(suggestions) ->
        {:ok, suggestions}

      {:ok, %{body: _}} ->
        {:ok, []}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
