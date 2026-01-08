defmodule Searex.Engines.Zlibrary do
  @moduledoc """
  Z-Library book search engine.
  Searches for books on Z-Library.

  See: https://z-lib.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://z-lib.org"

  @impl true
  def tags, do: ~w[books ebooks]

  @impl true
  def about do
    %Searex.About{
      website: "https://z-lib.org/",
      wikidata_id: "Q104863330",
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
      categories: ["books"],
      results_per_page: 50,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{@base_url}/s/?#{query_params}"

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
        |> Floki.find("div.resItemBox")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h3 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        author = element |> Floki.find("div.authors a") |> Floki.text() |> String.trim()
        publisher = element |> Floki.find("div.publisher") |> Floki.text() |> String.trim()
        year = element |> Floki.find("div.property_year div.property_value") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img") |> Floki.attribute("src") |> List.first()

        content_parts = [
          if(author != "", do: "by #{author}"),
          if(publisher != "", do: publisher),
          if(year != "", do: "(#{year})")
        ]

        content = content_parts |> Enum.reject(&is_nil/1) |> Enum.join(" | ")

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: content,
          thumbnail: thumbnail,
          author: author,
          engine: "zlibrary"
        }
    end
  end
end
