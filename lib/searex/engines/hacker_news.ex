defmodule Searex.Engines.HackerNews do
  @moduledoc """
  Hacker News search using Algolia API.
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://hn.algolia.com/api/v1"

  @impl true
  def about do
    %Searex.About{
      website: "https://news.ycombinator.com/",
      wikidata_id: "Q686797",
      official_api_documentation: "https://hn.algolia.com/api",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["it"],
      results_per_page: 30,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[news hackernews programming]

  @impl true
  def request(query, params \\ %{}) do
    search_type = if query == "", do: "search_by_date", else: "search"

    query_params = %{
      "page" => Map.get(params, "pageno", 1) - 1
    }

    query_params =
      if query == "" do
        Map.put(query_params, "tags", "front_page")
      else
        Map.merge(query_params, %{
          "query" => query,
          "hitsPerPage" => Map.get(params, "per_page", 30),
          "minWordSizefor1Typo" => 4,
          "minWordSizefor2Typos" => 8,
          "advancedSyntax" => "true",
          "ignorePlurals" => "false",
          "minProximity" => 7,
          "tagFilters" => "[\"story\",[]]",
          "typoTolerance" => "true",
          "queryType" => "prefixLast",
          "restrictSearchableAttributes" => ~s(["title","comment_text","url","story_text","author"]),
          "getRankingInfo" => "true"
        })
      end

    # Add time range filter if specified
    query_params =
      if Map.get(params, "time_range") do
        timestamp = get_time_range_timestamp(params["time_range"])
        Map.put(query_params, "numericFilters", "created_at_i>#{timestamp}")
      else
        query_params
      end

    url = "#{@base_url}/#{search_type}?#{encode_query(query_params)}"

    [
      url: url,
      headers: [{"accept", "application/json"}]
    ]
    |> Req.get()
    |> case do
      {:ok, %{status: 200, body: _body} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"hits" => hits}) do
    Enum.map(hits, &format_result/1)
  end

  def response(_), do: []

  defp format_result(hit) do
    object_id = hit["objectID"]
    points = hit["points"] || 0
    num_comments = hit["num_comments"] || 0
    metadata = format_metadata(points, num_comments)

    title = hit["title"] || "author: #{hit["author"]}"
    url = hit["url"] || hn_item_url(object_id)
    content = hit["url"] || hit["comment_text"] || hit["story_text"] || ""

    %SearchResult{
      title: title,
      url: url,
      content: content,
      author: hit["author"],
      published_date: DateTime.from_unix!(hit["created_at_i"]),
      metadata: metadata,
      engine: "hackernews"
    }
  end

  defp format_metadata(0, 0), do: ""
  defp format_metadata(points, num_comments), do: "points: #{points} | comments: #{num_comments}"

  defp hn_item_url(object_id), do: "https://news.ycombinator.com/item?id=#{object_id}"

  defp get_time_range_timestamp(time_range) do
    # Convert time_range (day, week, month, year) to timestamp
    now = DateTime.utc_now()

    multiplier =
      case time_range do
        "day" -> 1
        "week" -> 7
        "month" -> 30
        "year" -> 365
        _ -> 1
      end

    past =
      now
      |> DateTime.add(-multiplier * 24 * 60 * 60, :second)
      |> DateTime.to_unix()

    past
  end

  defp encode_query(params) do
    Enum.map_join(params, "&", fn {k, v} -> "#{URI.encode(k)}=#{URI.encode(to_string(v))}" end)
  end
end
