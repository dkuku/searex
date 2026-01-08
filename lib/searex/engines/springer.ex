defmodule Searex.Engines.Springer do
  @moduledoc """
  Springer Nature scientific publications search engine.
  Searches for academic papers and publications.

  See: https://www.springernature.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.springernature.com/metadata/json"

  @impl true
  def tags, do: ~w[science academic papers]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.springernature.com/",
      wikidata_id: "Q21096327",
      official_api_documentation: "https://dev.springernature.com/",
      use_official_api: true,
      require_api_key: true,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["science"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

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
