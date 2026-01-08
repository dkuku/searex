defmodule Searex.Engines.Bt4g do
  @moduledoc """
  BT4G torrent search engine.
  Searches for torrents on BT4G.

  See: https://bt4g.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://bt4g.org"

  @impl true
  def tags, do: ~w[torrents files]

  @impl true
  def about do
    %Searex.About{
      website: "https://bt4g.org/",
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
      paging: true,
      time_range_support: false,
      categories: ["files"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    search_url = "#{@base_url}/search/#{URI.encode(query)}/bysize/#{page}"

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
        |> Floki.find("div.search-ret-item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h5 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        size = element |> Floki.find("span.cpill") |> Floki.text() |> String.trim()
        date = element |> Floki.find("span.float-right") |> Floki.text() |> String.trim()

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "Size: #{size} | #{date}",
          engine: "bt4g"
        }
    end
  end
end
