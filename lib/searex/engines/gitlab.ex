defmodule Searex.Engines.GitLab do
  @moduledoc """
  GitLab project search engine implementation using GitLab Search API
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[it repositories gitlab]
  @url "https://gitlab.com/api/v4/projects"

  @impl true
  def about do
    %Searex.About{
      website: "https://gitlab.com",
      wikidata_id: "Q16639197",
      official_api_documentation: "https://docs.gitlab.com/ee/api/search.html",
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
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 50
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    query_params =
      Map.merge(
        %{
          "search" => query,
          "order_by" => params["sort"] || "stars",
          "sort" => "desc",
          "per_page" => params["per_page"] || 20,
          "page" => params["pageno"] || 1,
          "simple" => true
        },
        params
      )

    [
      url: @url,
      params: query_params,
      headers: [
        {"accept", "application/json"},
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
  def response(body) when is_list(body) do
    Enum.map(body, &format_result/1)
  end

  defp format_result(item) do
    %SearchResult{
      title: item["path_with_namespace"],
      url: item["web_url"],
      content: item["description"] || "",
      author: item["namespace"]["name"],
      published_date: parse_date(item["created_at"]),
      metadata: format_metadata(item),
      engine: "gitlab"
    }
  end

  defp format_metadata(item) do
    metadata = []

    metadata =
      if item["default_branch"],
        do: ["Branch: #{item["default_branch"]}" | metadata],
        else: metadata

    metadata =
      if item["star_count"], do: ["⭐ #{item["star_count"]}" | metadata], else: metadata

    metadata =
      if item["forks_count"], do: ["🍴 #{item["forks_count"]}" | metadata], else: metadata

    metadata =
      if item["open_issues_count"],
        do: ["🐛 #{item["open_issues_count"]}" | metadata],
        else: metadata

    metadata =
      if item["visibility"], do: ["Visibility: #{item["visibility"]}" | metadata], else: metadata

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
