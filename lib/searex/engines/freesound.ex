defmodule Searex.Engines.Freesound do
  @moduledoc """
  Freesound sound search.
  Searches for creative commons sounds and audio files.

  See: https://freesound.org
  Requires API key for full functionality.
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://freesound.org/apiv2/search/text/"
  @api_key System.get_env("FREESOUND_API_KEY", "")

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    fields = "name,url,download,created,description,type"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "fields" => fields,
        "token" => @api_key
      })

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
    description = result["description"] || ""
    content = String.slice(description, 0, 128)

    %SearchResult{
      url: result["url"],
      title: result["name"],
      content: content,
      published_date: parse_date(result["created"]),
      engine: "freesound",
      metadata: "Type: #{result["type"]}"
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
