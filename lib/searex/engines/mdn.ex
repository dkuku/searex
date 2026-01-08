defmodule Searex.Engines.Mdn do
  @moduledoc """
  MDN Web Docs search engine.
  Searches Mozilla Developer Network documentation.

  See: https://developer.mozilla.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://developer.mozilla.org/api/v1/search"

  @impl true
  def tags, do: ~w[it documentation web]

  @impl true
  def about do
    %Searex.About{
      website: "https://developer.mozilla.org/",
      wikidata_id: "Q3273508",
      official_api_documentation: "https://developer.mozilla.org/en-US/docs/MDN/Contribute",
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
      categories: ["it"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    locale = params["locale"] || "en-US"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "locale" => locale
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
  def response(%{"documents" => documents}) when is_list(documents) do
    Enum.map(documents, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    %SearchResult{
      url: "https://developer.mozilla.org#{doc["mdn_url"]}",
      title: doc["title"],
      content: doc["summary"] || "",
      engine: "mdn"
    }
  end
end
