defmodule Searex.Engines.Packages.RubyGems do
  @moduledoc false

  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package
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
