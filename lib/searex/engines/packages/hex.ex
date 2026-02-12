defmodule Searex.Engines.Packages.Hex do
  @moduledoc """
  Hex search engine
  """

  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package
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
