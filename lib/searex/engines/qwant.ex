defmodule Searex.Engines.Qwant do
  @moduledoc """
  Qwant search engine.
  A privacy-focused search engine based in France.

  See: https://www.qwant.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.qwant.com/v3"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.qwant.com/",
      wikidata_id: "Q14657870",
      official_api_documentation: nil,
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10
    safesearch = if params["safesearch"], do: 1, else: 0

    query_params =
      URI.encode_query(%{
        "q" => query,
        "count" => 10,
        "offset" => offset,
        "safesearch" => safesearch,
        "locale" => "en_US",
        "device" => "desktop"
      })

    search_url = "#{@api_url}/search/web?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"user-agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => %{"result" => %{"items" => %{"mainline" => mainline}}}}) when is_list(mainline) do
    mainline
    |> Enum.flat_map(fn section ->
      case section["type"] do
        "web" -> section["items"] || []
        _ -> []
      end
    end)
    |> Enum.map(&parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %SearchResult{
      url: item["url"],
      title: item["title"],
      content: item["desc"] || "",
      engine: "qwant"
    }
  end
end
