defmodule Searex.Engines.Voidlinux do
  @moduledoc """
  Void Linux packages search engine.
  Searches for packages in Void Linux repositories.

  See: https://voidlinux.org/packages/
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://xq-api.voidlinux.org/v1/query"

  @impl true
  def tags, do: ~w[packages it linux]

  @impl true
  def about do
    %Searex.About{
      website: "https://voidlinux.org/packages/",
      wikidata_id: "Q19310966",
      official_api_documentation: nil,
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["packages"],
      results_per_page: 50,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    arch = params["arch"] || "x86_64"

    search_url = "#{@api_url}/#{arch}?q=#{URI.encode(query)}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) when is_list(data) do
    Enum.map(data, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(pkg) do
    name = pkg["name"]
    github_slug = Regex.replace(~r/-(32bit|dbg)$/, name, "")

    %SearchResult{
      url: "https://github.com/void-linux/void-packages/tree/master/srcpkgs/#{github_slug}",
      title: name,
      content: "#{pkg["short_desc"]} - v#{pkg["version"]}_#{pkg["revision"]}",
      engine: "voidlinux"
    }
  end
end
