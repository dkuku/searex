defmodule Searex.Engines.Mixcloud do
  @moduledoc """
  Mixcloud music and cloudcast search engine implementation.
  Searches https://www.mixcloud.com for music cloudcasts.
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://api.mixcloud.com"
  @iframe_base "https://www.mixcloud.com/widget/iframe/?feed="

  @impl true
  def tags, do: ~w[music audio]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.mixcloud.com/",
      wikidata_id: "Q6883832",
      official_api_documentation: "http://www.mixcloud.com/developers/",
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
      categories: ["music"],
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

    query_params = URI.encode_query(%{q: query, type: "cloudcast", limit: 10, offset: offset})
    search_url = "#{@base_url}/search/?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) when is_list(data) do
    Enum.map(data, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    url = result["url"]

    %SearchResult{
      url: url,
      title: result["name"],
      content: get_in(result, ["user", "name"]) || "",
      thumbnail: get_in(result, ["pictures", "medium"]),
      published_date: parse_date(result["created_time"]),
      engine: "mixcloud",
      metadata: build_metadata(url)
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end

  defp build_metadata(url) do
    @iframe_base <> url
  end
end
