defmodule Searex.Engines.Packages.Crates do
  @moduledoc false

  @behaviour Searex.Engine

  alias Searex.Results.Package

  @impl true
  def about do
    %Searex.About{
      website: "https://crates.io",
      wikidata_id: "Q21996330",
      official_api_documentation: "https://crates.io/api-docs",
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
      categories: ["packages", "rust"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[it packages rust crates]
  @uri "https://crates.io/api/v1/crates"
  @per_page 10
  def query(query, params) do
    page = params[:page] || 1
    [q: query, page: page, per_page: @per_page]
  end

  @impl true
  def request(query, params \\ []) do
    Req.get(@uri, params: query(query, params))
  end

  @impl true
  def response(body) do
    body
    |> Map.get("crates")
    |> Enum.map(fn p ->
      %Package{
        repository: :crates,
        name: p["name"],
        url: p["homepage"],
        keywords: p["keywords"],
        description: p["description"],
        version: p["max_version"],
        published_date: p["updated_at"],
        links: Enum.reject([docs: p["documentation"], repo: p["repository"]], &(elem(&1, 1) == nil))
      }
    end)
  end
end
