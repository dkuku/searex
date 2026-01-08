defmodule Searex.Engines.Discourse do
  @moduledoc """
  Discourse forum search engine.
  Searches for posts in Discourse forums.

  See: https://discourse.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[social forums]

  @impl true
  def about do
    %Searex.About{
      website: "https://discourse.org/",
      wikidata_id: "Q15054354",
      official_api_documentation: "https://docs.discourse.org/",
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
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["base_url"] || "https://meta.discourse.org"
    page = params["pageno"] || 1
    order = params["order"] || "likes"

    q = "#{query} order:#{order}"

    query_params = URI.encode_query(%{"q" => q, "page" => page})
    search_url = "#{base_url}/search.json?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"x-requested-with", "XMLHttpRequest"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :base_url, base_url)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"posts" => posts, "topics" => topics}) when is_list(posts) and is_list(topics) do
    topics_map = Map.new(topics, fn t -> {t["id"], t} end)

    Enum.map(posts, fn post ->
      topic = Map.get(topics_map, post["topic_id"], %{})
      parse_result(post, topic)
    end)
  end

  def response(_), do: []

  defp parse_result(post, topic) do
    base_url = "https://meta.discourse.org"
    url = "#{base_url}/p/#{post["id"]}"
    title = topic["title"] || "Untitled"
    content = post["blurb"] || ""
    author = post["username"]
    published_date = parse_date(topic["created_at"])

    %SearchResult{
      url: url,
      title: title,
      content: content,
      author: author,
      published_date: published_date,
      engine: "discourse"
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
