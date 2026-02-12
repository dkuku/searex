defmodule Searex.Engines.AppleMaps do
  @moduledoc """
  Apple Maps search engine.
  Searches for locations on Apple Maps.

  See: https://www.apple.com/maps
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.apple-mapkit.com/v1/search"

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
