defmodule Searex.Engines.Npms do
  @moduledoc """
  npms.io NPM package search.
  Searches for npm packages.

  See: https://npms.io/
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.npms.io/v2/search"

  @impl true
  def tags, do: ~w[it packages javascript]

  @impl true
  def about do
    %Searex.About{
      website: "https://npms.io/",
      wikidata_id: "Q7067518",
      official_api_documentation: "https://api-docs.npms.io/",
      use_official_api: false,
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
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    from = (page - 1) * 25

    query_params = URI.encode_query(%{"from" => from, "q" => query, "size" => 25})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) do
    Enum.map(results, &format_result/1)
  end

  def response(_), do: []

  defp format_result(entry) do
    package = entry["package"]
    _flags = entry["flags"] || %{}

    author = get_in(package, ["author", "name"]) || ""
    version = package["version"] || ""
    description = package["description"] || ""

    %SearchResult{
      url: get_in(package, ["links", "npm"]),
      title: package["name"],
      content: description,
      author: author,
      published_date: parse_date(package["date"]),
      engine: "npms",
      metadata: "v#{version} by #{author}"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
