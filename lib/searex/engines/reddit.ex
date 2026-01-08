defmodule Searex.Engines.Reddit do
  @moduledoc """
  Reddit search engine.
  Searches for posts on Reddit.

  See: https://www.reddit.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.reddit.com"

  @impl true
  def tags, do: ~w[social news]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.reddit.com",
      wikidata_id: "Q1136",
      official_api_documentation: "https://www.reddit.com/dev/api",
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
      categories: ["social media"],
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    time_range = params["time_range"] || "all"
    after_param = params["after"] || ""

    query_params =
      URI.encode_query(%{
        "q" => query,
        "limit" => 25,
        "t" => time_range,
        "after" => after_param
      })

    search_url = "#{@base_url}/search.json?#{query_params}"

    case Req.get(search_url, headers: [{"user-agent", "Searex/1.0"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => %{"children" => children}}) when is_list(children) do
    Enum.map(children, fn %{"data" => data} -> parse_result(data) end)
  end

  def response(_), do: []

  defp parse_result(data) do
    content =
      case data["selftext"] do
        text when is_binary(text) and byte_size(text) > 500 ->
          String.slice(text, 0, 500) <> "..."

        text when is_binary(text) ->
          text

        _ ->
          ""
      end

    published_date = parse_unix_timestamp(data["created_utc"])

    %SearchResult{
      url: @base_url <> data["permalink"],
      title: data["title"],
      content: content,
      thumbnail: get_thumbnail(data["thumbnail"]),
      published_date: published_date,
      author: data["author"],
      engine: "reddit",
      metadata: "Score: #{data["score"]} | Comments: #{data["num_comments"]}"
    }
  end

  defp get_thumbnail(thumbnail) when thumbnail in ["self", "default", "nsfw", "", nil], do: nil
  defp get_thumbnail(thumbnail), do: thumbnail

  defp parse_unix_timestamp(nil), do: nil

  defp parse_unix_timestamp(timestamp) when is_number(timestamp) do
    DateTime.from_unix!(trunc(timestamp))
  end
end
