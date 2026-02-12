defmodule Searex.Engines.GitHubCode do
  @moduledoc """
  GitHub code search engine implementation using GitHub Search API
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult
  @url "https://api.github.com/search/code"

  @impl true
  def request(query, params \\ %{}) do
    query_params =
      Map.merge(
        %{
          "q" => build_query(query, params),
          "sort" => params["sort"] || "indexed",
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

  defp build_query(query, params) do
    query_parts = [query]

    query_parts =
      if params["language"],
        do: ["language:#{params["language"]}" | query_parts],
        else: query_parts

    query_parts =
      if params["extension"],
        do: ["extension:#{params["extension"]}" | query_parts],
        else: query_parts

    query_parts =
      if params["repo"], do: ["repo:#{params["repo"]}" | query_parts], else: query_parts

    Enum.join(query_parts, " ")
  end

  defp format_result(item) do
    %SearchResult{
      title: "#{item["repository"]["full_name"]}/#{item["name"]}",
      url: item["html_url"],
      content: get_code_snippet(item),
      author: item["repository"]["owner"]["login"],
      metadata: format_metadata(item),
      engine: "github_code"
    }
  end

  defp get_code_snippet(item) do
    case item["text_matches"] do
      [match | _] when is_map(match) ->
        fragment = match["fragment"] || ""
        # Clean up the fragment and limit its length
        fragment
        |> String.replace(~r/\s+/, " ")
        |> String.trim()
        |> String.slice(0, 200)

      _ ->
        ""
    end
  end

  defp format_metadata(item) do
    metadata = []

    metadata =
      if item["repository"]["language"],
        do: ["Language: #{item["repository"]["language"]}" | metadata],
        else: metadata

    metadata =
      if item["repository"]["stargazers_count"],
        do: ["⭐ #{item["repository"]["stargazers_count"]}" | metadata],
        else: metadata

    metadata = ["Path: #{item["path"]}" | metadata]

    metadata =
      if file_size = item["size"],
        do: ["Size: #{format_bytes(file_size)}" | metadata],
        else: metadata

    Enum.join(metadata, " • ")
  end

  defp format_bytes(bytes) when bytes < 1024, do: "#{bytes}B"
  defp format_bytes(bytes) when bytes < 1024 * 1024, do: "#{Float.round(bytes / 1024, 1)}KB"

  defp format_bytes(bytes) when bytes < 1024 * 1024 * 1024, do: "#{Float.round(bytes / (1024 * 1024), 1)}MB"

  defp format_bytes(bytes), do: "#{Float.round(bytes / (1024 * 1024 * 1024), 1)}GB"
end
