defmodule Searex.Engines.MicrosoftLearn do
  @moduledoc """
  Microsoft Learn search engine.
  Searches Microsoft's technical knowledge base.

  See: https://learn.microsoft.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://learn.microsoft.com/api/search"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    locale = params["language"] || "en-us"
    skip = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "search" => query,
        "locale" => locale,
        "$top" => 10,
        "$skip" => skip,
        "expandScope" => "true"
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
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    %SearchResult{
      url: result["url"],
      title: result["title"],
      content: result["description"] || "",
      engine: "microsoft_learn"
    }
  end
end
