defmodule Searex.Engines.Livespace do
  @moduledoc """
  LiveSpace live streaming search engine.
  Searches for live streams on LiveSpace.

  See: https://live.space
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://backend.live.space/search/public/stream"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "page" => page - 1,
        "searchKey" => query,
        "size" => 10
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
  def response(%{"result" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    %SearchResult{
      url: result["url"] || "",
      title: result["title"] || "",
      content: result["description"] || "",
      thumbnail: result["thumbnailUrl"],
      engine: "livespace"
    }
  end
end
