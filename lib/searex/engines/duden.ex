defmodule Searex.Engines.Duden do
  @moduledoc """
  Duden German dictionary search engine.
  Searches for German word definitions on Duden.

  See: https://www.duden.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.duden.de"

  @impl true
  def tags, do: ~w[dictionary german]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.duden.de",
      wikidata_id: "Q73624591",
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
      categories: ["dictionaries"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    search_url =
      if page == 1 do
        "#{@base_url}/suchen/dudenonline/#{URI.encode(query)}"
      else
        "#{@base_url}/suchen/dudenonline/#{URI.encode(query)}?page=#{page - 1}"
      end

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:ok, %{status: 404}} ->
        {:ok, %{body: ""}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("section:not(.essay)")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h2 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: content,
          engine: "duden"
        }
    end
  end
end
