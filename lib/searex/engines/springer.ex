defmodule Searex.Engines.Springer do
  @moduledoc """
  Springer Nature scientific publications search engine.
  Searches for academic papers and publications.

  See: https://www.springernature.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.springernature.com/metadata/json"

  @impl true
  def request(query, params \\ %{}) do
    api_key = params["api_key"] || ""
    page = params["pageno"] || 1
    start = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "q" => query,
        "s" => start,
        "p" => 10,
        "api_key" => api_key
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"records" => records}) when is_list(records) do
    Enum.map(records, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(record) do
    url =
      case record["url"] do
        [%{"value" => value} | _] -> String.replace(value, "http://", "https://", global: false)
        _ -> ""
      end

    authors =
      case record["creators"] do
        creators when is_list(creators) ->
          Enum.map_join(creators, ", ", fn c -> c["creator"] || "" end)

        _ ->
          ""
      end

    %SearchResult{
      url: url,
      title: record["title"] || "",
      content: "#{authors}\n#{record["abstract"] || ""}",
      engine: "springer"
    }
  end
end
