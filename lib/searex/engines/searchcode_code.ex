defmodule Searex.Engines.SearchcodeCode do
  @moduledoc """
  Searchcode code search engine.
  Searches for source code across repositories.

  See: https://searchcode.com/
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://searchcode.com/api/codesearch_I/"

  @impl true
  def tags, do: ~w[it code programming]

  @impl true
  def about do
    %Searex.About{
      website: "https://searchcode.com/",
      wikidata_id: nil,
      official_api_documentation: "https://searchcode.com/api/",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      # API has broken pagination
      paging: false,
      time_range_support: false,
      categories: ["it"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    _lines =
      result["lines"]
      |> Enum.map(fn {line_num, code} -> {String.to_integer(line_num), code} end)
      |> Enum.sort()

    %SearchResult{
      url: result["url"],
      title: "#{result["name"]} - #{result["filename"]}",
      content: "Repository: #{result["repo"]}",
      engine: "searchcode_code",
      metadata: "Filename: #{result["filename"]} | Lines: #{map_size(result["lines"])}"
    }
  end
end
