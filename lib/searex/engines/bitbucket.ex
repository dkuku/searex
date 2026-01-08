defmodule Searex.Engines.Bitbucket do
  @moduledoc """
  Bitbucket repository search engine implementation using Bitbucket Cloud API
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[it repositories bitbucket]
  @url "https://api.bitbucket.org/2.0/repositories"

  @impl true
  def about do
    %Searex.About{
      website: "https://bitbucket.org",
      wikidata_id: "Q2493781",
      official_api_documentation: "https://developer.atlassian.com/cloud/bitbucket/rest/intro/",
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
      language_support: true,
      max_page: 50
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    # Build search query for Bitbucket
    search_query = build_search_query(query, params)

    query_params =
      Map.merge(
        %{
          "q" => search_query,
          "sort" => get_sort_param(params["sort"]),
          "pagelen" => params["per_page"] || 20,
          "page" => params["pageno"] || 1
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
  def response(%{"values" => repos}) do
    Enum.map(repos, &format_result/1)
  end

  defp build_search_query(query, params) do
    query_parts = ["name~\"#{query}\""]

    query_parts =
      if params["language"],
        do: ["language=\"#{params["language"]}\"" | query_parts],
        else: query_parts

    query_parts =
      if params["owner"], do: ["owner.username=\"#{params["owner"]}\"" | query_parts], else: query_parts

    Enum.join(query_parts, " AND ")
  end

  defp get_sort_param(sort) do
    case sort do
      "updated" -> "-updated_on"
      "created" -> "-created_on"
      "name" -> "name"
      _ -> "-updated_on"
    end
  end

  defp format_result(repo) do
    %SearchResult{
      title: repo["full_name"],
      url: repo["links"]["html"]["href"],
      content: repo["description"] || "",
      author: repo["owner"]["display_name"],
      published_date: parse_date(repo["created_on"]),
      metadata: format_metadata(repo),
      engine: "bitbucket"
    }
  end

  defp format_metadata(repo) do
    metadata = []

    metadata =
      if repo["language"], do: ["Language: #{repo["language"]}" | metadata], else: metadata

    metadata =
      case repo["size"] do
        size when is_integer(size) and size > 0 ->
          ["Size: #{format_bytes(size)}" | metadata]

        _ ->
          metadata
      end

    metadata =
      if repo["is_private"], do: ["🔒 Private" | metadata], else: ["🌐 Public" | metadata]

    metadata =
      if repo["has_issues"], do: ["🐛 Issues enabled" | metadata], else: metadata

    metadata =
      if repo["has_wiki"], do: ["📖 Wiki enabled" | metadata], else: metadata

    updated_date = format_updated_date(repo["updated_on"])
    metadata = if updated_date, do: ["Updated: #{updated_date}" | metadata], else: metadata

    Enum.join(metadata, " • ")
  end

  defp format_bytes(bytes) when is_integer(bytes) and bytes < 1024, do: "#{bytes}B"
  defp format_bytes(bytes) when is_integer(bytes) and bytes < 1024 * 1024, do: "#{Float.round(bytes / 1024, 1)}KB"

  defp format_bytes(bytes) when is_integer(bytes) and bytes < 1024 * 1024 * 1024,
    do: "#{Float.round(bytes / (1024 * 1024), 1)}MB"

  defp format_bytes(bytes) when is_integer(bytes), do: "#{Float.round(bytes / (1024 * 1024 * 1024), 1)}GB"

  defp format_updated_date(nil), do: nil

  defp format_updated_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} ->
        datetime |> DateTime.to_date() |> Date.to_string()

      _ ->
        nil
    end
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
