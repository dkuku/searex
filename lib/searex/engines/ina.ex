defmodule Searex.Engines.Ina do
  @moduledoc """
  INA (Institut National de l'Audiovisuel) video search engine.
  Searches for French audiovisual archives.

  See: https://www.ina.fr
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.ina.fr"

  @impl true
  def tags, do: ~w[videos archives french]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.ina.fr/",
      wikidata_id: "Q1665109",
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
      categories: ["videos"],
      results_per_page: 12,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = page * 12

    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/ajax/recherche?#{query_params}&espace=1&sort=pertinence&order=desc&offset=#{offset}"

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
        |> Floki.find("div#searchHits > div")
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
        title = element |> Floki.find("div.title-bloc-small") |> Floki.text() |> String.trim()
        content = element |> Floki.find("div.sous-titre-fonction") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img") |> Floki.attribute("data-src") |> List.first()
        date = element |> Floki.find("div.dateAgenda") |> Floki.text() |> String.trim()

        %SearchResult{
          url: @base_url <> link,
          title: title,
          content: "#{date} #{content}",
          thumbnail: thumbnail,
          engine: "ina"
        }
    end
  end
end
