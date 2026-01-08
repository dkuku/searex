defmodule Searex.Engines.Ads do
  @moduledoc """
  NASA Astrophysics Data System search engine.
  Searches for astronomy and physics papers on ADS.

  See: https://ui.adsabs.harvard.edu
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.adsabs.harvard.edu/v1/search"
  @result_base_url "https://ui.adsabs.harvard.edu/abs/"

  @impl true
  def tags, do: ~w[science publications astronomy]

  @impl true
  def about do
    %Searex.About{
      website: "https://ui.adsabs.harvard.edu/",
      wikidata_id: "Q752099",
      official_api_documentation: "https://ui.adsabs.harvard.edu/help/api/api-docs.html",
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
    page = params["pageno"] || 1
    api_key = params["api_key"] || Application.get_env(:searex, :ads_api_key, "")
    start = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "q" => query,
        "rows" => 10,
        "start" => start,
        "fl" => "bibcode,author,title,abstract,doi,date"
      })

    search_url = "#{@api_url}/query?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"authorization", "Bearer #{api_key}"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"response" => %{"docs" => docs}}) when is_list(docs) do
    Enum.map(docs, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    authors =
      case doc["author"] do
        [first | _] -> first <> " et al."
        _ -> ""
      end

    title =
      case doc["title"] do
        [t | _] -> t
        _ -> ""
      end

    published_date = parse_date(doc["date"])

    %SearchResult{
      url: @result_base_url <> (doc["bibcode"] || "") <> "/",
      title: title,
      content: doc["abstract"] || "",
      author: authors,
      published_date: published_date,
      engine: "ads"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string <> "T00:00:00Z") do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
