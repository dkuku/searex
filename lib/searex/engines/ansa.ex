defmodule Searex.Engines.Ansa do
  @moduledoc """
  ANSA news search engine.
  Searches for news articles on ANSA (Italian news agency).

  See: https://www.ansa.it
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.ansa.it"

  @impl true
  def tags, do: ~w[news italian]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.ansa.it",
      wikidata_id: "Q392934",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["news"],
      results_per_page: 12,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    start = (page - 1) * 12

    query_params =
      URI.encode_query(%{
        "start" => start,
        "any" => query,
        "sort" => "data:desc"
      })

    search_url = "#{@base_url}/ricerca/ansait/search.shtml?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("article.news")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> Floki.attribute("href") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        title = element |> Floki.find("h3, h2") |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img") |> Floki.attribute("src") |> List.first()

        url = if String.starts_with?(link, "http"), do: link, else: @base_url <> link

        %SearchResult{
          url: url,
          title: title,
          content: content,
          thumbnail: thumbnail,
          engine: "ansa"
        }
    end
  end
end
