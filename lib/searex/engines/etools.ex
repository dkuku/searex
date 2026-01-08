defmodule Searex.Engines.Etools do
  @moduledoc """
  eTools meta search engine.
  Swiss meta search engine.

  See: https://www.etools.ch
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.etools.ch"

  @impl true
  def tags, do: ~w[general web meta]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.etools.ch/",
      wikidata_id: nil,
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
      categories: ["general"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    safesearch = if params["safesearch"], do: "true", else: "false"
    language = params["language"] || "en"

    query_params =
      URI.encode_query(%{
        "query" => query,
        "country" => language,
        "safeSearch" => safesearch
      })

    search_url = "#{@base_url}/search.do?#{query_params}"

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
        |> Floki.find("div.result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.title") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("div.text") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: content,
          engine: "etools"
        }
    end
  end
end
