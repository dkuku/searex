defmodule Searex.Engines.Iqiyi do
  @moduledoc """
  iQiyi Chinese video search engine.
  Searches for videos on iQiyi.

  See: https://www.iqiyi.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://mesh.if.iqiyi.com/portal/lw/search/homePageV3"

  @impl true
  def tags, do: ~w[videos chinese]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.iqiyi.com/",
      wikidata_id: "Q15913890",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["videos"],
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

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
