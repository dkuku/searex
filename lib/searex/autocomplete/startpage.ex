defmodule Searex.Autocomplete.Startpage do
  @moduledoc """
  Startpage autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, locale, timeout) do
    lang = locale |> String.split("-") |> List.first()

    lang_map = %{
      "da" => "dansk",
      "de" => "deutsch",
      "en" => "english",
      "es" => "espanol",
      "fr" => "francais",
      "nb" => "norsk",
      "nl" => "nederlands",
      "pl" => "polski",
      "pt" => "portugues",
      "sv" => "svenska"
    }

    lui = Map.get(lang_map, lang, "english")

    url =
      "https://www.startpage.com/suggestions?" <>
        URI.encode_query(
          q: query,
          format: "opensearch",
          segment: "startpage.defaultffx",
          lui: lui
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
