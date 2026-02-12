defmodule Searex.Engines.Pinterest do
  @moduledoc """
  Pinterest image search engine.
  Searches for pins on Pinterest.

  See: https://www.pinterest.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @base_url "https://www.pinterest.com"

  @impl true
  def request(query, params \\ %{}) do
    bookmark = params["bookmark"] || ""

    args = %{
      "options" => %{
        "query" => query,
        "bookmarks" => [bookmark]
      },
      "context" => %{}
    }

    search_url = "#{@base_url}/resource/BaseSearchResource/get/?data=#{Jason.encode!(args)}"

    headers = [
      {"x-pinterest-appstate", "active"},
      {"x-pinterest-source-url", "/ideas/"},
      {"x-pinterest-pws-handler", "www/ideas.js"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"resource_response" => %{"data" => %{"results" => results}}})
      when is_list(results) do
    results
    |> Enum.reject(fn r -> r["type"] == "story" end)
    |> Enum.map(&parse_result/1)
    |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    url = result["link"] || "#{@base_url}/pin/#{result["id"]}/"
    title = result["title"] || result["grid_title"] || "Untitled"
    #    content = get_in(result, ["rich_summary", "display_description"]) || ""
    img_src = get_in(result, ["images", "orig", "url"])
    thumbnail = get_in(result, ["images", "236x", "url"])

    if img_src do
      %Image{
        name: title,
        url: url,
        img_src: img_src,
        thumbnail: thumbnail,
        licenses: [],
        engine: "pinterest"
      }
    end
  end
end
