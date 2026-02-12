defmodule Searex.Engines.IlPost do
  @moduledoc """
  Il Post Italian news search engine.
  Searches for news articles on Il Post.

  See: https://www.ilpost.it
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.ilpost.org/search/api/site_search/"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "qs" => query,
        "pg" => page,
        "sort" => "date_d",
        "filters" => "ctype:articoli"
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"docs" => docs}) when is_list(docs) do
    Enum.map(docs, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    %SearchResult{
      url: doc["link"],
      title: doc["title"],
      content: doc["summary"] || "",
      thumbnail: doc["image"],
      engine: "il_post"
    }
  end
end
