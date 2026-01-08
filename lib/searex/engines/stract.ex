defmodule Searex.Engines.Stract do
  @moduledoc """
  Stract search engine.
  Independent open source search engine.

  See: https://stract.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://stract.com/beta/api/search"

  @impl true
  def tags, do: ~w[general web privacy]

  @impl true
  def about do
    %Searex.About{
      website: "https://stract.com/",
      wikidata_id: nil,
      official_api_documentation: "https://stract.com/beta/api/docs/#/search/api",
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
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    region = params["region"] || "All"

    body =
      Jason.encode!(%{
        "query" => query,
        "page" => page - 1,
        "selectedRegion" => region
      })

    headers = [
      {"accept", "application/json"},
      {"content-type", "application/json"}
    ]

    case Req.post(@api_url, body: body, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"webpages" => webpages}) when is_list(webpages) do
    Enum.map(webpages, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    content =
      case result["snippet"] do
        %{"text" => %{"fragments" => fragments}} when is_list(fragments) ->
          Enum.map_join(fragments, "", & &1["text"])

        _ ->
          ""
      end

    %SearchResult{
      url: result["url"],
      title: result["title"],
      content: content,
      engine: "stract"
    }
  end
end
