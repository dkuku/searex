defmodule Searex.Engines.Recoll do
  @moduledoc """
  Recoll local file search engine.
  Searches local files via Recoll web interface.

  See: https://www.lesbonscomptes.com/recoll/
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["base_url"] || "http://localhost:8080"
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    query_params =
      URI.encode_query(%{
        "query" => query,
        "page" => offset
      })

    search_url = "#{base_url}/json?#{query_params}"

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

  defp parse_result(result) do
    %SearchResult{
      url: result["url"] || "",
      title: result["title"] || result["filename"] || "",
      content: result["abstract"] || "",
      engine: "recoll"
    }
  end
end
