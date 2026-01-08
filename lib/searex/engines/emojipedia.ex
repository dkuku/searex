defmodule Searex.Engines.Emojipedia do
  @moduledoc """
  Emojipedia emoji search engine implementation.

  Emojipedia is an emoji reference website which documents the meaning and
  common usage of emoji characters in the Unicode Standard. It is owned by Zedge
  since 2021.

  See: https://en.wikipedia.org/wiki/Emojipedia
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://emojipedia.org"

  @impl true
  def tags, do: ~w[emoji unicode]

  @impl true
  def about do
    %Searex.About{
      website: "https://emojipedia.org",
      wikidata_id: "Q22908129",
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
      categories: [],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{q: query})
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
    |> Floki.find("div[class^='EmojisList'] > a")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    url =
      element
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    title = Floki.text(element)

    %SearchResult{
      url: url,
      title: title,
      content: "",
      engine: "emojipedia"
    }
  end
end
