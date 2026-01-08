defmodule Searex.Engines.Forgejo do
  @moduledoc """
  Forgejo repository search engine implementation using Forgejo API
  This is a generic Forgejo engine that can be configured for different instances
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[it repositories forgejo]

  # Default to codeberg.org which runs Forgejo, but this can be configured
  @default_instance "https://codeberg.org"

  @impl true
  def about do
    %Searex.About{
      website: "https://forgejo.org",
      wikidata_id: "Q115214267",
      official_api_documentation: "https://forgejo.org/docs/latest/user/api-usage/",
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
      max_page: 50
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["instance"] || @default_instance
    url = "#{base_url}/api/v1/repos/search"

    query_params =
      Map.merge(
        %{
          "q" => query,
          "sort" => params["sort"] || "stars",
          "order" => "desc",
          "limit" => params["per_page"] || 30,
          "page" => params["pageno"] || 1
        },
        Map.delete(params, "instance")
      )

    [
      url: url,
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
      engine: "forgejo"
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

    # Extract instance from URL for metadata
    instance = extract_instance(repo["html_url"])
    metadata = if instance, do: ["Instance: #{instance}" | metadata], else: metadata

    Enum.join(metadata, " • ")
  end

  defp extract_instance(url) when is_binary(url) do
    case URI.parse(url) do
      %URI{host: host} when is_binary(host) -> host
      _ -> nil
    end
  end

  defp extract_instance(_), do: nil

  defp parse_date(nil), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
