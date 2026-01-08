defmodule Searex.Engines.Wikispecies do
  @moduledoc """
  Wikispecies search engine.
  Searches for species information on Wikispecies.

  See: https://species.wikimedia.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://species.wikimedia.org/w/api.php"

  @impl true
  def tags, do: ~w[science biology wiki]

  @impl true
  def about do
    %Searex.About{
      website: "https://species.wikimedia.org/",
      wikidata_id: "Q13679",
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
      categories: ["science"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params =
      URI.encode_query(%{
        "action" => "query",
        "list" => "search",
        "srsearch" => query,
        "format" => "json",
        "srlimit" => 20
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"query" => %{"search" => results}}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    title = result["title"]

    %SearchResult{
      url: "https://species.wikimedia.org/wiki/#{URI.encode(title)}",
      title: title,
      content: html_to_text(result["snippet"] || ""),
      engine: "wikispecies"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end
end
