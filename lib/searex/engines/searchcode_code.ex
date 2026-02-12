defmodule Searex.Engines.SearchcodeCode do
  @moduledoc """
  Searchcode code search engine.
  Searches for source code across repositories.

  See: https://searchcode.com/
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://searchcode.com/api/codesearch_I/"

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
