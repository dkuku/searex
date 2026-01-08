defmodule Searex.Engines.Bilibili do
  @moduledoc """
  Bilibili video search engine.
  Searches for videos on Bilibili.

  See: https://www.bilibili.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://api.bilibili.com"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.bilibili.com",
      wikidata_id: "Q3077586",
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
      categories: ["videos"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "keyword" => query,
        "page" => page,
        "pagesize" => 20,
        "search_type" => "video"
      })

    search_url = "#{@base_url}/x/web-interface/search/type?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => %{"result" => results}}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    bvid = item["bvid"]
    title = html_to_text(item["title"] || "")
    description = html_to_text(item["description"] || "")
    thumbnail = "https:" <> (item["pic"] || "")
    author = item["author"]
    duration = item["duration"]
    play_count = item["play"]
    published = parse_timestamp(item["pubdate"])

    %SearchResult{
      url: "https://www.bilibili.com/video/#{bvid}",
      title: title,
      content: description,
      thumbnail: thumbnail,
      author: author,
      length: duration,
      views: play_count,
      published_date: published,
      engine: "bilibili"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end

  defp parse_timestamp(nil), do: nil

  defp parse_timestamp(timestamp) when is_integer(timestamp) do
    DateTime.from_unix!(timestamp)
  end

  defp parse_timestamp(_), do: nil
end
