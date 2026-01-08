defmodule Searex.Engines.Packages.Hex do
  @moduledoc """
  Hex search engine
  """

  @behaviour Searex.Engine

  alias Searex.Results.Package

  @impl true
  def about do
    %Searex.About{
      website: "https://hex.pm",
      wikidata_id: "Q17000326",
      official_api_documentation: "https://hex.pm/docs/api",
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
      categories: ["packages", "elixir"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[it packages elixir hex]
  @uri "https://hex.pm/api/packages/"
  def query(query, _params) do
    [search: query]
  end

  @impl true
  def request(query, params \\ []) do
    Req.get(@uri, params: query(query, params))
  end

  @impl true
  def response(body) do
    Enum.map(body, fn p ->
      meta = Map.get(p, "meta", %{})

      %Package{
        name: p["name"],
        url: p["html_url"],
        description: meta["description"],
        licenses: meta["licenses"] || [],
        maintainers: meta["maintainers"] || [],
        version: p["latest_version"],
        published_date: p["updated_at"],
        links: [docs: p["docs_html_url"]] ++ Enum.to_list(meta["links"] || [])
      }
    end)
  end
end
