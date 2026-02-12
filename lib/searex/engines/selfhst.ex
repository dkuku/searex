defmodule Searex.Engines.Selfhst do
  @moduledoc """
  selfh.st/icons - A collection of logos for self-hosted dashboards.

  See: https://selfh.st/icons/
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @cdn_base_url "https://cdn.jsdelivr.net/gh/selfhst/icons"

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@cdn_base_url}/index.json"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url, query: query}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(items) when is_list(items) do
    Enum.map(items, &format_result/1)
  end

  def response(_), do: []

  defp format_result(item) do
    # Find available format
    img_format =
      cond do
        item["SVG"] == "Yes" -> "svg"
        item["PNG"] == "Yes" -> "png"
        item["WebP"] == "Yes" -> "webp"
        true -> "svg"
      end

    reference = item["Reference"]
    img_src = "#{@cdn_base_url}/#{img_format}/#{reference}.#{img_format}"

    %Image{
      name: item["Name"] || "Untitled",
      url: img_src,
      thumbnail: img_src,
      licenses: [],
      version: img_format,
      published_date: parse_date(item["CreatedAt"]),
      creators: nil,
      keywords: [],
      engine: "selfhst",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: nil
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
