defmodule Searex.Engines.Photon do
  @moduledoc """
  Photon geocoding search engine.
  Searches for locations using Photon (OpenStreetMap-based geocoder).

  See: https://photon.komoot.io
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://photon.komoot.io/api"

  @impl true
  def request(query, params \\ %{}) do
    language = params["language"] || "en"
    limit = params["limit"] || 10

    query_params = URI.encode_query(%{"q" => query, "lang" => language, "limit" => limit})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"features" => features}) when is_list(features) do
    Enum.map(features, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(%{"properties" => props, "geometry" => geometry}) do
    name = props["name"] || ""
    city = props["city"]
    state = props["state"]
    country = props["country"]
    osm_type = props["osm_type"]
    osm_id = props["osm_id"]

    address_parts = [city, state, country] |> Enum.reject(&is_nil/1) |> Enum.join(", ")
    title = if name == "", do: address_parts, else: name

    coords = geometry["coordinates"]
    {lon, lat} = if coords, do: {Enum.at(coords, 0), Enum.at(coords, 1)}, else: {nil, nil}

    url =
      if osm_type && osm_id do
        "https://www.openstreetmap.org/#{osm_type}/#{osm_id}"
      else
        "https://www.openstreetmap.org/?mlat=#{lat}&mlon=#{lon}"
      end

    %SearchResult{
      url: url,
      title: title,
      content: address_parts,
      engine: "photon",
      metadata: if(lat && lon, do: "#{lat}, #{lon}")
    }
  end

  defp parse_result(_), do: nil
end
