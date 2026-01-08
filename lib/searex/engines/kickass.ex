defmodule Searex.Engines.Kickass do
  @moduledoc """
  Kickass Torrents search engine.
  Searches for torrents on Kickass Torrents.

  See: https://kickasstorrents.to
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://kickasstorrents.to"

  @impl true
  def tags, do: ~w[files torrents]

  @impl true
  def about do
    %Searex.About{
      website: "https://kickasstorrents.to",
      wikidata_id: "Q17062285",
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
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    search_url = "#{@base_url}/usearch/#{URI.encode(query)}/#{page}/"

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
        |> Floki.find("table.data tr")
        |> Enum.drop(1)
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)
        |> Enum.sort_by(& &1.metadata, :desc)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    link = row |> Floki.find("a.cellMainLink") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = row |> Floki.find("span.font11px") |> Floki.text() |> String.trim()
        seeds = row |> Floki.find("td.green") |> Floki.text() |> String.trim() |> parse_int()
        leeches = row |> Floki.find("td.red") |> Floki.text() |> String.trim() |> parse_int()
        filesize = row |> Floki.find("td.nobr") |> Floki.text() |> String.trim()

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "#{content} | Size: #{filesize} | Seeds: #{seeds} | Leeches: #{leeches}",
          engine: "kickass",
          metadata: seeds
        }
    end
  end

  defp parse_int(""), do: 0

  defp parse_int(str) do
    case Integer.parse(str) do
      {n, _} -> n
      :error -> 0
    end
  end
end
