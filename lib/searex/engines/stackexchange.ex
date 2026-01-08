defmodule Searex.Engines.StackExchange do
  @moduledoc """
  Stack Exchange search engine.
  Searches across Stack Exchange network sites.

  See: https://stackexchange.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.stackexchange.com/2.3"

  @impl true
  def tags, do: ~w[it qa stackoverflow]

  @impl true
  def about do
    %Searex.About{
      website: "https://stackexchange.com",
      wikidata_id: "Q3495447",
      official_api_documentation: "https://api.stackexchange.com/docs",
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
      categories: ["it"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    site = params["site"] || "stackoverflow"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "pagesize" => 20,
        "order" => "desc",
        "sort" => "relevance",
        "site" => site
      })

    search_url = "#{@api_url}/search/advanced?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"items" => items}) when is_list(items) do
    Enum.map(items, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    tags = item["tags"] || []
    tags_str = Enum.join(tags, ", ")

    content =
      case item["body_markdown"] do
        nil -> "Tags: #{tags_str}"
        body -> String.slice(body, 0, 300)
      end

    published_date = parse_unix_timestamp(item["creation_date"])

    %SearchResult{
      url: item["link"],
      title: html_decode(item["title"] || "Untitled"),
      content: content,
      published_date: published_date,
      author: get_in(item, ["owner", "display_name"]),
      engine: "stackexchange",
      metadata: "Score: #{item["score"] || 0} | Answers: #{item["answer_count"] || 0}"
    }
  end

  defp parse_unix_timestamp(nil), do: nil

  defp parse_unix_timestamp(timestamp) when is_integer(timestamp) do
    DateTime.from_unix!(timestamp)
  end

  defp html_decode(text) do
    text
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
  end
end
