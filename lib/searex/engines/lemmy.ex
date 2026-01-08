defmodule Searex.Engines.Lemmy do
  @moduledoc """
  Lemmy search engine.
  Searches for posts and communities on Lemmy instances.

  See: https://join-lemmy.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://lemmy.ml"

  @impl true
  def tags, do: ~w[social fediverse]

  @impl true
  def about do
    %Searex.About{
      website: "https://join-lemmy.org/",
      wikidata_id: "Q84777032",
      official_api_documentation: "https://join-lemmy.org/docs/en/contributors/04-api.html",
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
      categories: ["social media"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    instance_url = params["instance_url"] || @base_url

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "limit" => 20,
        "type_" => "All",
        "sort" => "TopAll"
      })

    search_url = "#{instance_url}/api/v3/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"posts" => posts}) when is_list(posts) do
    Enum.map(posts, &parse_post/1)
  end

  def response(_), do: []

  defp parse_post(%{"post" => post, "creator" => creator, "community" => community}) do
    published_date = parse_date(post["published"])

    %SearchResult{
      url: post["ap_id"],
      title: post["name"],
      content: post["body"] || "",
      thumbnail: post["thumbnail_url"],
      author: creator["name"],
      published_date: published_date,
      engine: "lemmy",
      metadata: "Community: #{community["name"]}"
    }
  end

  defp parse_post(_), do: nil

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
