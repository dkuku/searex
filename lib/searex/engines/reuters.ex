defmodule Searex.Engines.Reuters do
  @moduledoc """
  Reuters news search engine.
  Searches for news articles on Reuters.

  See: https://www.reuters.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.reuters.com"

  @impl true
  def tags, do: ~w[news]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.reuters.com",
      wikidata_id: "Q130879",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["news"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    args = %{
      "keyword" => query,
      "offset" => offset,
      "orderby" => "relevance",
      "size" => 20,
      "website" => "reuters"
    }

    encoded_args = args |> Jason.encode!() |> URI.encode()
    search_url = "#{@base_url}/pf/api/v3/content/fetch/articles-by-search-v2?query=#{encoded_args}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"result" => %{"articles" => articles}}) when is_list(articles) do
    Enum.map(articles, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(article) do
    published_date = parse_date(article["display_time"])
    thumbnail = get_in(article, ["thumbnail", "url"])

    %SearchResult{
      url: @base_url <> article["canonical_url"],
      title: article["title"] || article["web"],
      content: article["description"] || "",
      thumbnail: thumbnail,
      published_date: published_date,
      engine: "reuters"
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
