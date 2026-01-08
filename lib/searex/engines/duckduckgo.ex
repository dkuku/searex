defmodule Searex.Engines.DuckDuckGo do
  @moduledoc """
  DuckDuckGo search engine implementation
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[general web]
  @url "https://html.duckduckgo.com/html"

  @impl true
  def about do
    %Searex.About{
      website: "https://duckduckgo.com",
      wikidata_id: "Q12805",
      official_api_documentation: "https://api.duckduckgo.com/api",
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["general", "web"],
      results_per_page: 30,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    query_params =
      Map.merge(
        %{
          "q" => query,
          "kl" => "us-en",
          "kp" => get_safesearch(params)
        },
        params
      )

    [url: @url, form: query_params]
    |> Req.post()
    |> case do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    {:ok, document} = Floki.parse_document(body)

    document
    |> Floki.find(".result.results_links_deep")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(html) do
    result_title_a = Floki.find(html, ".result__title a")
    title = result_title_a |> Floki.text() |> String.trim()
    url = result_title_a |> Floki.attribute("href") |> List.first()
    content = html |> Floki.find(".result__snippet") |> Floki.text() |> String.trim()

    %SearchResult{
      title: title,
      url: url,
      content: content,
      engine: "duckduckgo"
    }
  end

  defp get_safesearch(params) do
    case params["safesearch"] do
      # Off
      0 -> "-2"
      # Moderate
      1 -> "0"
      # Strict
      2 -> "1"
      # Default to moderate
      _ -> "0"
    end
  end
end
