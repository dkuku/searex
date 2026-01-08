defmodule Searex.Engines.Mojeek do
  @moduledoc """
  Mojeek search engine.
  An independent search engine based in the UK.

  See: https://www.mojeek.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.mojeek.com"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.mojeek.com/",
      wikidata_id: "Q60747299",
      official_api_documentation: "https://www.mojeek.com/services/api.html",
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
    offset = (page - 1) * 10
    safe = if params["safesearch"], do: 1, else: 0

    query_params =
      URI.encode_query(%{
        "q" => query,
        "s" => offset,
        "safe" => safe
      })

    search_url = "#{@base_url}/search?#{query_params}"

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
        |> Floki.find("ul.results-standard li a.ob")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    href = element |> Floki.attribute("href") |> List.first()

    title = element |> Floki.find("../h2/a") |> Floki.text() |> String.trim()
    content = element |> Floki.find("../p.s") |> Floki.text() |> String.trim()

    if href do
      %SearchResult{
        url: href,
        title: if(title == "", do: href, else: title),
        content: content,
        engine: "mojeek"
      }
    end
  end
end
