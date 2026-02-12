defmodule Searex.Engines.Packages.Npm do
  @moduledoc false

  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package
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
