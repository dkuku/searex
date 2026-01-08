defmodule Searex.Engines.Alpinelinux do
  @moduledoc """
  Alpine Linux package search engine.
  Searches for packages in Alpine Linux repositories.

  See: https://pkgs.alpinelinux.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://pkgs.alpinelinux.org/packages"

  @impl true
  def tags, do: ~w[packages linux alpine]

  @impl true
  def about do
    %Searex.About{
      website: "https://alpinelinux.org/",
      wikidata_id: "Q4033826",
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
      categories: ["packages", "it"],
      results_per_page: 50,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "name" => query,
        "branch" => "edge",
        "page" => page
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("table.pure-table tbody tr")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    cells = Floki.find(row, "td")

    case cells do
      [
        pkg_cell,
        version_cell,
        _project_cell,
        _license_cell,
        branch_cell,
        repo_cell,
        arch_cell,
        _maintainer_cell,
        _date_cell
      ] ->
        pkg_link = pkg_cell |> Floki.find("a") |> List.first()
        name = pkg_link |> Floki.text() |> String.trim()
        href = pkg_link |> Floki.attribute("href") |> List.first() || ""
        version = version_cell |> Floki.text() |> String.trim()
        branch = branch_cell |> Floki.text() |> String.trim()
        repo = repo_cell |> Floki.text() |> String.trim()
        arch = arch_cell |> Floki.text() |> String.trim()

        %SearchResult{
          url: "https://pkgs.alpinelinux.org#{href}",
          title: name,
          content: "Version: #{version} | Branch: #{branch} | Repo: #{repo} | Arch: #{arch}",
          engine: "alpinelinux"
        }

      _ ->
        nil
    end
  end
end
