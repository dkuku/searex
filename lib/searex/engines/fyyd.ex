defmodule Searex.Engines.Fyyd do
  @moduledoc """
  Fyyd podcast search engine implementation
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Http
  alias Searex.Results.SearchResult

  @base_url "https://api.fyyd.de"

  @impl true
  def request(query, params \\ %{}) do
    page = (params["pageno"] || 1) - 1

    query_params = [term: query, count: 10, page: page]
    url = Http.build_url(@base_url, "/0.2/search/podcast", query_params)

    Http.get_json(url)
  end

  @impl true
  def response(%{"data" => data}) when is_list(data) do
    Enum.map(data, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    %SearchResult{
      url: result["htmlURL"],
      title: result["title"],
      content: result["description"] || "",
      thumbnail: result["smallImageURL"],
      published_date: parse_date(result["status_since"]),
      metadata: build_metadata(result),
      engine: "fyyd"
    }
  end

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string <> "Z") do
      {:ok, datetime, _} ->
        datetime

      {:error, _} ->
        # Try parsing the format from the Python code: 'YYYY-MM-DD HH:MM:SS'
        case NaiveDateTime.from_iso8601(String.replace(date_string, " ", "T")) do
          {:ok, naive_dt} -> DateTime.from_naive!(naive_dt, "Etc/UTC")
          {:error, _} -> nil
        end
    end
  end

  defp parse_date(_), do: nil

  defp build_metadata(result) do
    rank = result["rank"] || "N/A"
    episode_count = result["episode_count"] || 0
    "Rank: #{rank} || #{episode_count} episodes"
  end
end
