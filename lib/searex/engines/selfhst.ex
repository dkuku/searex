defmodule Searex.Engines.Selfhst do
  @moduledoc """
  selfh.st/icons - A collection of logos for self-hosted dashboards.

  See: https://selfh.st/icons/
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @cdn_base_url "https://cdn.jsdelivr.net/gh/selfhst/icons"

  @impl true
  def tags, do: ~w[images icons logos]

  @impl true
  def about do
    %Searex.About{
      website: "https://selfh.st/icons/",
      wikidata_id: nil,
      official_api_documentation: "https://selfh.st/icons-about/",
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
      categories: ["images", "icons"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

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
