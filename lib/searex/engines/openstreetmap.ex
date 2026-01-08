defmodule Searex.Engines.Openstreetmap do
  @moduledoc """
  OpenStreetMap search engine.
  Searches for locations using Nominatim.

  See: https://www.openstreetmap.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://nominatim.openstreetmap.org"

  @impl true
  def tags, do: ~w[map location]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.openstreetmap.org/",
      wikidata_id: "Q936",
      official_api_documentation: "https://nominatim.org/release-docs/develop/api/Search/",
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
      categories: ["map"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    language = params["language"] || "en"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "format" => "jsonv2",
        "addressdetails" => 1,
        "limit" => 10,
        "accept-language" => language
      })

    search_url = "#{@base_url}/search?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"user-agent", "Searex/1.0"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(results) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    osm_type = item["osm_type"]
    osm_id = item["osm_id"]
    url = "https://openstreetmap.org/#{osm_type}/#{osm_id}"

    %SearchResult{
      url: url,
      title: item["display_name"],
      content: item["type"] || "",
      engine: "openstreetmap",
      metadata: "#{item["lat"]}, #{item["lon"]}"
    }
  end
end
