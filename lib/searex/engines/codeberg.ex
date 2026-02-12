defmodule Searex.Engines.Codeberg do
  @moduledoc """
  Codeberg repository search engine implementation using Forgejo API
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult
  @url "https://codeberg.org/api/v1/repos/search"

  @impl true
  def request(query, params \\ %{}) do
    query_params =
      Map.merge(
        %{
          "q" => query,
          "sort" => params["sort"] || "stars",
          "order" => "desc",
          "limit" => params["per_page"] || 30,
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
  def response(%{"data" => repos}) do
    Enum.map(repos, &format_result/1)
  end

  defp format_result(repo) do
    %SearchResult{
      title: repo["full_name"],
      url: repo["html_url"],
      content: repo["description"] || "",
      author: repo["owner"]["login"],
      published_date: parse_date(repo["created_at"]),
      metadata: format_metadata(repo),
      engine: "codeberg"
    }
  end

  defp format_metadata(repo) do
    metadata = []

    metadata =
      if repo["language"], do: ["Language: #{repo["language"]}" | metadata], else: metadata

    metadata =
      if repo["stars_count"], do: ["⭐ #{repo["stars_count"]}" | metadata], else: metadata

    metadata =
      if repo["forks_count"], do: ["🍴 #{repo["forks_count"]}" | metadata], else: metadata

    metadata =
      if repo["open_issues_count"],
        do: ["🐛 #{repo["open_issues_count"]}" | metadata],
        else: metadata

    metadata =
      if repo["private"], do: ["🔒 Private" | metadata], else: ["🌐 Public" | metadata]

    metadata =
      if repo["default_branch"],
        do: ["Branch: #{repo["default_branch"]}" | metadata],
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
