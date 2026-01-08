defmodule Searex.Engines.XpathEngine do
  @moduledoc """
  Generic XPath-based search engine.
  Configurable engine for scraping HTML pages using XPath selectors.

  This is a base engine that can be configured with custom XPath selectors.
  """
  @behaviour Searex.Engine

  @impl true
  def tags, do: ~w[general configurable]

  @impl true
  def about do
    %Searex.About{
      website: nil,
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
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
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    search_url = params["search_url"] || ""
    page = params["pageno"] || 1

    url =
      search_url
      |> String.replace("{query}", URI.encode(query))
      |> String.replace("{pageno}", to_string(page))

    case Req.get(url) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :params, params)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    # This is a generic engine - actual parsing depends on configuration
    # For now, return empty results as this requires XPath configuration
    []
  end

  def response(_), do: []
end
