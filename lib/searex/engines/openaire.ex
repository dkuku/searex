defmodule Searex.Engines.Openaire do
  @moduledoc """
  OpenAIRE research data search engine.
  Searches for open access research publications and datasets.

  See: https://explore.openaire.eu
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.openaire.eu/search/publications"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "keywords" => query,
        "page" => page,
        "size" => 10,
        "format" => "json"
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
  def response(%{"response" => %{"results" => %{"result" => results}}}) when is_list(results) do
    results |> Enum.map(&parse_result/1) |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(%{"metadata" => %{"oaf:entity" => %{"oaf:result" => result}}}) do
    title = get_in(result, ["title", "$"]) || get_in(result, ["title", Access.at(0), "$"])
    url = get_in(result, ["pid", "$"]) || ""
    description = get_in(result, ["description", "$"]) || ""

    if title do
      %SearchResult{
        url: url,
        title: title,
        content: String.slice(description, 0, 300),
        engine: "openaire"
      }
    end
  end

  defp parse_result(_), do: nil
end
