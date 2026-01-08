defmodule Searex.Engines.Chefkoch do
  @moduledoc """
  Chefkoch recipe search engine.
  Searches for recipes on Chefkoch (German cooking site).

  See: https://www.chefkoch.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.chefkoch.de/v2/search/recipe"

  @impl true
  def tags, do: ~w[recipes food german]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.chefkoch.de",
      wikidata_id: "Q1067349",
      official_api_documentation: nil,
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
      categories: ["recipes"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    query_params =
      URI.encode_query(%{
        "query" => query,
        "offset" => offset,
        "limit" => 20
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
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(%{"recipe" => recipe}) do
    thumbnail = get_in(recipe, ["previewImageUrlTemplate"])
    thumbnail = if thumbnail, do: String.replace(thumbnail, "<format>", "crop-360x240")

    %SearchResult{
      url: recipe["siteUrl"],
      title: recipe["title"],
      content: recipe["subtitle"] || "",
      thumbnail: thumbnail,
      engine: "chefkoch"
    }
  end

  defp parse_result(_), do: nil
end
