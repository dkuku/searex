defmodule Searex.Engines.GitHub do
  @moduledoc """
  GitHub repository search engine implementation using GitHub Search API
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[it repositories github]
  @url "https://api.github.com/search/repositories"

  @impl true
  def about do
    %Searex.About{
      website: "https://github.com",
      wikidata_id: "Q364",
      official_api_documentation: "https://docs.github.com/en/rest/search",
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
      categories: ["it", "repositories"],
      results_per_page: 30,
      safesearch: false,
      language_support: false,
      max_page: 34
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    query_params =
      Map.merge(
        %{
          "q" => query,
          "sort" => params["sort"] || "stars",
          "order" => "desc",
          "per_page" => params["per_page"] || 30,
          "page" => params["pageno"] || 1
        },
        params
      )

    [
      url: @url,
      params: query_params,
      headers: [
        {"accept", "application/vnd.github.v3+json"},
        {"user-agent", "Searex"}
      ]
    ]
    |> Req.get()
    |> case do
      {:ok, %{status: 200, body: _body} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"items" => items}) do
    Enum.map(items, &format_result/1)
  end

  defp format_result(item) do
    %SearchResult{
      title: item["full_name"],
      url: item["html_url"],
      content: item["description"] || "",
      author: item["owner"]["login"],
      published_date: parse_date(item["created_at"]),
      metadata: format_metadata(item),
      engine: "github"
    }
  end

  defp format_metadata(item) do
    metadata = []

    metadata =
      if item["language"], do: ["Language: #{item["language"]}" | metadata], else: metadata

    metadata =
      if item["stargazers_count"],
        do: ["⭐ #{item["stargazers_count"]}" | metadata],
        else: metadata

    metadata =
      if item["forks_count"], do: ["🍴 #{item["forks_count"]}" | metadata], else: metadata

    metadata =
      if item["open_issues_count"],
        do: ["🐛 #{item["open_issues_count"]}" | metadata],
        else: metadata

    Enum.join(metadata, " • ")
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
