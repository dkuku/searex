defmodule Searex.Engines.DockerHub do
  @moduledoc """
  Docker Hub search engine.
  Searches for Docker images on Docker Hub.

  See: https://hub.docker.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Package

  @base_url "https://hub.docker.com"
  @page_size 10

  @impl true
  def tags, do: ~w[it packages docker containers]

  @impl true
  def about do
    %Searex.About{
      website: "https://hub.docker.com",
      wikidata_id: "Q100769064",
      official_api_documentation: "https://docs.docker.com/registry/spec/api/",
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
      categories: ["it", "packages"],
      results_per_page: @page_size,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    from = @page_size * (page - 1)

    query_params =
      URI.encode_query(%{
        "query" => query,
        "from" => from,
        "size" => @page_size
      })

    search_url = "#{@base_url}/api/search/v3/catalog/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    source = item["source"]
    is_official = source in ["store", "official"]
    slug = item["slug"] || ""

    url =
      if is_official do
        "#{@base_url}/_/#{slug}"
      else
        "#{@base_url}/r/#{slug}"
      end

    star_count = item["star_count"] || 0
    pull_count = get_pull_count(item["rate_plans"] || [])
    architectures = get_architectures(item["rate_plans"] || [])

    popularity =
      if pull_count do
        "#{pull_count} pulls, #{star_count} stars"
      else
        "#{star_count} stars"
      end

    published = parse_date(item["updated_at"] || item["created_at"])

    logo_url = item["logo_url"] || %{}
    _thumbnail = logo_url["large"] || logo_url["small"]

    %Package{
      name: item["name"],
      url: url,
      description: item["short_description"],
      maintainers: [get_in(item, ["publisher", "name"]) || ""],
      published_date: published,
      keywords: architectures,
      repository: popularity
    }
  end

  defp get_pull_count(rate_plans) do
    rate_plans
    |> Enum.flat_map(fn plan -> plan["repositories"] || [] end)
    |> Enum.map(fn repo -> repo["pull_count"] end)
    |> Enum.reject(&is_nil/1)
    |> List.first()
  end

  defp get_architectures(rate_plans) do
    rate_plans
    |> Enum.flat_map(fn plan -> plan["architectures"] || [] end)
    |> Enum.map(fn arch -> arch["name"] end)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
