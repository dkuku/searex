defmodule Searex.Engines.Marginalia do
  @moduledoc """
  Marginalia search engine.
  An independent search engine focusing on non-commercial content.

  See: https://search.marginalia.nu
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://api.marginalia.nu"

  @impl true
  def request(query, params \\ %{}) do
    count = params["count"] || 20

    query_params = URI.encode_query(%{"query" => query, "count" => count, "index" => 0})
    search_url = "#{@base_url}/public/search/#{URI.encode(query)}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %SearchResult{
      url: item["url"],
      title: item["title"],
      content: item["description"] || "",
      engine: "marginalia"
    }
  end
end
