defmodule Searex.Engines.Tagesschau do
  @moduledoc """
  Tagesschau German news search engine.
  Searches for news on Tagesschau.

  See: https://tagesschau.de
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.tagesschau.de"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "searchText" => query,
        "pageSize" => 10,
        "resultPage" => page - 1
      })

    search_url = "#{@base_url}/api2u/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"searchResults" => results}) when is_list(results) do
    results |> Enum.map(&parse_result/1) |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    url = item["shareURL"] || item["detailsweb"] || ""
    thumbnail = get_in(item, ["teaserImage", "imageVariants", "16x9-256"])

    %SearchResult{
      url: url,
      title: item["title"] || "",
      content: item["firstSentence"] || "",
      thumbnail: thumbnail,
      engine: "tagesschau"
    }
  end
end
