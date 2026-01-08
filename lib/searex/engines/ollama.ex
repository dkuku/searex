defmodule Searex.Engines.Ollama do
  @moduledoc """
  Ollama AI model search.
  Searches for AI models on Ollama.

  See: https://ollama.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://ollama.com"

  @impl true
  def tags, do: ~w[it repos ai models]

  @impl true
  def about do
    %Searex.About{
      website: "https://ollama.com",
      wikidata_id: "Q124636097",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["it", "repos"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/search?#{query_params}"

    case Req.get(search_url) do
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
    |> Floki.find("li[x-test-model]")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    title =
      element
      |> Floki.find("span[x-test-search-response-title]")
      |> Floki.text()
      |> String.trim()

    content =
      element
      |> Floki.find("p.max-w-lg.break-words")
      |> Floki.text()
      |> String.trim()

    url =
      element
      |> Floki.find("a")
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    published_date = parse_date(element)

    %SearchResult{
      url: url,
      title: title,
      content: content,
      published_date: published_date,
      engine: "ollama"
    }
  end

  defp parse_date(element) do
    date_str =
      element
      |> Floki.find("span.flex.items-center")
      |> Floki.attribute("title")
      |> List.first()

    if date_str do
      # Try parsing format: "Dec 25, 2024 01:00 PM UTC"
      case DateTime.from_iso8601(date_str) do
        {:ok, datetime, _} -> datetime
        _ -> nil
      end
    end
  end
end
