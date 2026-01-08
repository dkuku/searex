defmodule Searex.Engines.Packages.Npm do
  @moduledoc false

  @behaviour Searex.Engine

  alias Searex.Results.Package

  @impl true
  def about do
    %Searex.About{
      website: "https://www.npmjs.com",
      wikidata_id: "Q7067518",
      official_api_documentation: "https://api-docs.npms.io/",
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
      categories: ["packages", "javascript"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[it packages js npm]
  @uri "https://api.npms.io/v2/search"
  @per_page 20
  def query(query, params) do
    page = params[:page] || 0
    [q: query, from: page, size: @per_page]
  end

  @impl true
  def request(query, params \\ []) do
    Req.get(@uri, params: query(query, params))
  end

  @impl true
  def response(body) do
    body
    |> Map.get("results")
    |> Enum.map(fn %{"package" => p} ->
      %Package{
        repository: :npm,
        name: p["name"],
        url: p["links"]["homepage"],
        description: p["description"],
        keywords: p["keywords"],
        maintainers: Enum.map(p["maintainers"], & &1["username"]),
        version: p["version"],
        published_date: p["date"],
        links: Enum.to_list(p["links"])
      }
    end)
  end
end
