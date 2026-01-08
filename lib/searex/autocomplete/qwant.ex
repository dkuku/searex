defmodule Searex.Autocomplete.Qwant do
  @moduledoc """
  Qwant autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, locale, timeout) do
    url =
      "https://api.qwant.com/v3/suggest?" <>
        URI.encode_query(q: query, locale: String.replace(locale, "-", "_"), version: "2")

    case Http.get(url, timeout: timeout) do
      {:ok, %{body: %{"status" => "success", "data" => %{"items" => items}}}} ->
        suggestions = Enum.map(items, & &1["value"])
        {:ok, suggestions}

      {:ok, %{body: _}} ->
        {:ok, []}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
