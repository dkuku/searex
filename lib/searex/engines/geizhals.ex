defmodule Searex.Engines.Geizhals do
  @moduledoc """
  Geizhals price comparison search engine.
  German price comparison website.

  See: https://geizhals.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://geizhals.de"

  @impl true
  def tags, do: ~w[shopping german prices]

  @impl true
  def about do
    %Searex.About{
      website: "https://geizhals.de",
      wikidata_id: "Q15977657",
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
      time_range_support: false,
      categories: ["shopping"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "fs" => query,
        "pg" => page,
        "toggle_all" => 1
      })

    search_url = "#{@base_url}/?#{query_params}"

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
        |> Floki.find("article.listview__item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.listview__name-link") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3.listview__name") |> Floki.text() |> String.trim()
        price = element |> Floki.find("a.listview__price-link") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img.listview__image") |> Floki.attribute("src") |> List.first()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> "/" <> href

        %SearchResult{
          url: url,
          title: title,
          content: "Price: #{price}",
          thumbnail: thumbnail,
          engine: "geizhals"
        }
    end
  end
end
