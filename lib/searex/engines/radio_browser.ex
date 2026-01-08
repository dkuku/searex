defmodule Searex.Engines.RadioBrowser do
  @moduledoc """
  Radio Browser search engine.
  Searches for radio stations on RadioBrowser.

  See: https://www.radio-browser.info
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://de1.api.radio-browser.info"

  @impl true
  def tags, do: ~w[music radio]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.radio-browser.info/",
      wikidata_id: "Q111664849",
      official_api_documentation: "https://de1.api.radio-browser.info/",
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
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "name" => query,
        "order" => "votes",
        "offset" => offset,
        "limit" => 10,
        "hidebroken" => "true",
        "reverse" => "true"
      })

    search_url = "#{@api_url}/json/stations/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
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

  defp parse_result(station) do
    url = station["homepage"] || station["url_resolved"]
    tags = station["tags"] |> String.split(",") |> Enum.join(", ")

    content_parts = [
      if(tags != "", do: tags),
      station["state"],
      station["country"]
    ]

    content = content_parts |> Enum.reject(&is_nil/1) |> Enum.join(" | ")

    thumbnail =
      case station["favicon"] do
        nil -> nil
        "" -> nil
        url -> String.replace(url, "http://", "https://")
      end

    %SearchResult{
      url: url,
      title: station["name"],
      content: content,
      thumbnail: thumbnail,
      engine: "radio_browser"
    }
  end
end
