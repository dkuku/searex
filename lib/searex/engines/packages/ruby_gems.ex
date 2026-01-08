defmodule Searex.Engines.Packages.RubyGems do
  @moduledoc false

  @behaviour Searex.Engine

  alias Searex.Results.Package

  @impl true
  def about do
    %Searex.About{
      website: "https://rubygems.org",
      wikidata_id: "Q1137564",
      official_api_documentation: "https://guides.rubygems.org/rubygems-org-api/",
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
      categories: ["packages", "ruby"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def tags, do: ~w[it packages ruby gems]
  # @page_size 30
  @uri "https://rubygems.org/api/v1/search.json"
  def query(query, params) do
    page = params[:page] || 1
    [query: query, page: page]
  end

  @impl true
  def request(query, params \\ []) do
    Req.get(@uri, params: query(query, params))
  end

  @impl true
  def response(body) do
    Enum.map(body, fn p ->
      %Package{
        repository: :ruby_gems,
        name: p["name"],
        url: p["homepage_uri"],
        description: p["info"],
        licenses: p["licenses"] || [],
        maintainers: List.wrap(p["authors"]),
        version: p["version"],
        links:
          Enum.reduce(p, [], fn {k, v}, acc ->
            if String.ends_with?(k, "_uri") and v != nil do
              [{String.trim_leading(k, "_uri"), v} | acc]
            else
              acc
            end
          end)
      }
    end)
  end
end
