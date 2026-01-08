defmodule Searex.Engines.Baidu do
  @moduledoc """
  Baidu search engine.
  Chinese web search engine.

  See: https://www.baidu.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.baidu.com"

  @impl true
  def tags, do: ~w[general web chinese]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.baidu.com",
      wikidata_id: "Q14772",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "wd" => query,
        "rn" => 10,
        "pn" => offset,
        "tn" => "json"
      })

    search_url = "#{@base_url}/s?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"feed" => %{"entry" => entries}}) when is_list(entries) do
    Enum.map(entries, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(entry) do
    %SearchResult{
      url: entry["url"],
      title: html_to_text(entry["title"] || ""),
      content: html_to_text(entry["abs"] || ""),
      engine: "baidu"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end
end
