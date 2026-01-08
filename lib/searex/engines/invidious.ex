defmodule Searex.Engines.Invidious do
  @moduledoc """
  Invidious video search engine.
  Searches for videos on Invidious (YouTube alternative frontend).

  See: https://invidious.io
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @default_instance "https://vid.puffyan.us"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://invidious.io/",
      wikidata_id: "Q79343316",
      official_api_documentation: "https://docs.invidious.io/api/",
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
    instance = params["instance"] || @default_instance

    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{instance}/api/v1/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :instance, instance)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(results) when is_list(results) do
    results |> Enum.map(&parse_result/1) |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(%{"type" => "video"} = video) do
    thumbnail =
      case video["videoThumbnails"] do
        [first | _] -> first["url"]
        _ -> nil
      end

    %SearchResult{
      url: "https://www.youtube.com/watch?v=#{video["videoId"]}",
      title: video["title"],
      content: video["description"] || "",
      thumbnail: thumbnail,
      author: video["author"],
      engine: "invidious"
    }
  end

  defp parse_result(_), do: nil
end
