defmodule Searex.Engines.Wikidata do
  @moduledoc """
  Wikidata search engine.
  Searches for entities on Wikidata.

  See: https://www.wikidata.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.wikidata.org"

  @impl true
  def request(query, params \\ %{}) do
    language = params["language"] || "en"

    query_params =
      URI.encode_query(%{
        "action" => "wbsearchentities",
        "search" => query,
        "language" => language,
        "limit" => 20,
        "format" => "json"
      })

    search_url = "#{@base_url}/w/api.php?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"search" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %SearchResult{
      url: item["concepturi"],
      title: item["label"] || item["id"],
      content: item["description"] || "",
      engine: "wikidata",
      metadata: item["id"]
    }
  end
end
