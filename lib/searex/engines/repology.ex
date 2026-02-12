defmodule Searex.Engines.Repology do
  @moduledoc """
  Repology package search engine.
  Searches for packages across multiple repositories.

  See: https://repology.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package

  @base_url "https://repology.org"

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"search" => query})
    search_url = "#{@base_url}/api/v1/projects/?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(data) when is_map(data) do
    Enum.map(data, fn {pkgname, repositories} -> parse_result(pkgname, repositories) end)
  end

  def response(_), do: []

  defp parse_result(pkgname, repositories) do
    latest_version = find_latest_version(repositories)
    description = most_common(Enum.map(repositories, & &1["summary"]))
    visible_name = most_common(Enum.map(repositories, & &1["visiblename"]))
    licenses = repositories |> Enum.flat_map(&(&1["licenses"] || [])) |> most_common_single()
    repos = repositories |> Enum.map(& &1["repo"]) |> Enum.uniq()

    %Package{
      name: visible_name || pkgname,
      url: "#{@base_url}/project/#{pkgname}/versions",
      description: description,
      version: latest_version,
      licenses: if(licenses, do: [licenses], else: []),
      keywords: repos
    }
  end

  defp find_latest_version(repositories) do
    newest = Enum.find(repositories, fn repo -> repo["status"] == "newest" end)

    if newest do
      newest["version"]
    else
      repositories
      |> Enum.map(& &1["version"])
      |> most_common()
    end
  end

  defp most_common(items) do
    items
    |> Enum.reject(&is_nil/1)
    |> Enum.frequencies()
    |> Enum.max_by(fn {_, count} -> count end, fn -> {nil, 0} end)
    |> elem(0)
  end

  defp most_common_single(items) do
    items
    |> Enum.reject(&is_nil/1)
    |> Enum.frequencies()
    |> Enum.max_by(fn {_, count} -> count end, fn -> {nil, 0} end)
    |> elem(0)
  end
end
