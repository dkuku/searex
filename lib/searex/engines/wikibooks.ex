defmodule Searex.Engines.Wikibooks do
  @moduledoc """
  Wikibooks search engine.
  Searches for free textbooks and manuals on Wikibooks.

  See: https://www.wikibooks.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[books education wiki]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.wikibooks.org/",
      wikidata_id: "Q367",
      official_api_documentation: "https://www.mediawiki.org/wiki/API:Main_page",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    language = params["language"] || "en"

    api_url = "https://#{language}.wikibooks.org/w/api.php"

    params = [
      srsearch: URI.encode(query),
      action: "query",
      list: "search",
      format: "json",
      srlimit: 20
    ]

    case Req.get(api_url, params: params, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :language, language)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"query" => %{"search" => results}}) when is_list(results) do
    Enum.map(results, fn result -> parse_result(result, "en") end)
  end

  def response(_), do: []

  defp parse_result(result, language) do
    title = result["title"]

    %SearchResult{
      url: "https://#{language}.wikibooks.org/wiki/#{URI.encode(title)}",
      title: title,
      content: html_to_text(result["snippet"] || ""),
      engine: "wikibooks"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end
end
