defmodule Searex.Engines.AppleMaps do
  @moduledoc """
  Apple Maps search engine.
  Searches for locations on Apple Maps.

  See: https://www.apple.com/maps
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.apple-mapkit.com/v1/search"

  @impl true
  def tags, do: ~w[map location]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.apple.com/maps/",
      wikidata_id: "Q276101",
      official_api_documentation: nil,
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
    token = get_token()

    query_params = URI.encode_query(%{"q" => query, "lang" => language})
    search_url = "#{@api_url}?#{query_params}&mkjsVersion=5.72.53"

    headers = [
      {"accept", "application/json"},
      {"authorization", "Bearer #{token}"}
    ]

    case Req.get(search_url, headers: headers) do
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

  defp parse_result(result) do
    lat = get_in(result, ["center", "lat"])
    lon = get_in(result, ["center", "lng"])

    %SearchResult{
      url: result["placecardUrl"],
      title: result["name"],
      content: format_address(result),
      engine: "apple_maps",
      metadata: if(lat && lon, do: "#{lat}, #{lon}")
    }
  end

  defp format_address(result) do
    parts = [
      result["subThoroughfare"],
      result["thoroughfare"],
      result["locality"],
      result["postCode"],
      result["country"]
    ]

    parts |> Enum.reject(&is_nil/1) |> Enum.join(", ")
  end

  defp get_token do
    Application.get_env(:searex, :apple_maps_token, "")
  end
end
