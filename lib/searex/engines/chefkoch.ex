defmodule Searex.Engines.Chefkoch do
  @moduledoc """
  Chefkoch recipe search engine.
  Searches for recipes on Chefkoch (German cooking site).

  See: https://www.chefkoch.de
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.chefkoch.de/v2/search/recipe"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    query_params =
      URI.encode_query(%{
        "query" => query,
        "offset" => offset,
        "limit" => 20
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

  defp parse_result(%{"recipe" => recipe}) do
    thumbnail = get_in(recipe, ["previewImageUrlTemplate"])
    thumbnail = if thumbnail, do: String.replace(thumbnail, "<format>", "crop-360x240")

    %SearchResult{
      url: recipe["siteUrl"],
      title: recipe["title"],
      content: recipe["subtitle"] || "",
      thumbnail: thumbnail,
      engine: "chefkoch"
    }
  end

  defp parse_result(_), do: nil
end
