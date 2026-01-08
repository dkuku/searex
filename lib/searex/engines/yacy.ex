defmodule Searex.Engines.Yacy do
  @moduledoc """
  YaCy distributed search engine.
  Peer-to-peer search engine.

  See: https://yacy.net
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[general web privacy p2p]

  @impl true
  def about do
    %Searex.About{
      website: "https://yacy.net/",
      wikidata_id: "Q1759675",
      official_api_documentation: "https://wiki.yacy.net/index.php/Dev:API",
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
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["base_url"] || "https://yacy.searchlab.eu"
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "query" => query,
        "startRecord" => offset,
        "maximumRecords" => 10,
        "contentdom" => "text",
        "resource" => "global"
      })

    search_url = "#{base_url}/yacysearch.json?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"channels" => [%{"items" => items} | _]}) when is_list(items) do
    Enum.map(items, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %SearchResult{
      url: item["link"] || "",
      title: item["title"] || "",
      content: html_to_text(item["description"] || ""),
      engine: "yacy"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end
end
