defmodule Searex.Engines.Yep do
  @moduledoc """
  Yep search engine.
  A privacy-focused general search engine.

  See: https://yep.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.yep.com"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://yep.com/",
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 20,
      safesearch: true,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    safesearch =
      case params["safesearch"] do
        true -> "strict"
        false -> "off"
        _ -> "moderate"
      end

    query_params =
      URI.encode_query(%{
        "client" => "web",
        "no_correct" => "false",
        "q" => query,
        "safeSearch" => safesearch,
        "type" => "web"
      })

    search_url = "#{@api_url}/fs/2/search?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"referer", "https://yep.com/"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response([_, %{"results" => results}]) when is_list(results) do
    results
    |> Enum.filter(fn r -> r["type"] == "Organic" end)
    |> Enum.map(&parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    %SearchResult{
      url: result["url"],
      title: result["title"],
      content: html_to_text(result["snippet"] || ""),
      engine: "yep"
    }
  end

  defp html_to_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} -> Floki.text(doc)
      _ -> html
    end
  end
end
