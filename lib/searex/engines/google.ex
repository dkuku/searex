defmodule Searex.Engines.Google do
  @moduledoc """
  Google search engine.
  The world's most popular search engine.

  See: https://www.google.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.google.com"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.google.com",
      wikidata_id: "Q9366",
      official_api_documentation: "https://developers.google.com/custom-search",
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
      categories: ["general"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    start = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "q" => query,
        "start" => start,
        "num" => 10
      })

    search_url = "#{@base_url}/search?#{query_params}"

    headers = [
      {"user-agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"}
    ]

    case Req.get(search_url, headers: headers) do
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
        |> Floki.find("div.g")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3") |> Floki.text() |> String.trim()
        content = element |> Floki.find("div[data-sncf]") |> Floki.text() |> String.trim()

        if title != "" && String.starts_with?(href, "http") do
          %SearchResult{
            url: href,
            title: title,
            content: content,
            engine: "google"
          }
        end
    end
  end
end
