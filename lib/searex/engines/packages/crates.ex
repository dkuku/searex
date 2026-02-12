defmodule Searex.Engines.Packages.Crates do
  @moduledoc false

  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package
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
