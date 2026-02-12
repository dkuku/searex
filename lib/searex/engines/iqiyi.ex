defmodule Searex.Engines.Iqiyi do
  @moduledoc """
  iQiyi Chinese video search engine.
  Searches for videos on iQiyi.

  See: https://www.iqiyi.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://mesh.if.iqiyi.com/portal/lw/search/homePageV3"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "key" => query,
        "pageNum" => page,
        "pageSize" => 25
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
  def response(%{"data" => %{"templates" => templates}}) when is_list(templates) do
    templates |> Enum.map(&parse_result/1) |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(%{"albumInfo" => album}) do
    url = String.replace(album["pageUrl"] || "", "http://", "https://")

    %SearchResult{
      url: url,
      title: album["title"] || "",
      content: get_in(album, ["brief", "value"]) || "",
      thumbnail: album["img"],
      engine: "iqiyi"
    }
  end

  defp parse_result(_), do: nil
end
