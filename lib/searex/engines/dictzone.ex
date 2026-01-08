defmodule Searex.Engines.Dictzone do
  @moduledoc """
  Dictzone dictionary search engine.
  Searches for translations on dictzone.com.

  See: https://dictzone.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://dictzone.com"

  @impl true
  def tags, do: ~w[translate dictionary]

  @impl true
  def about do
    %Searex.About{
      website: "https://dictzone.com/",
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
      categories: ["general", "translate"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    from_lang = params["from_lang"] || "english"
    to_lang = params["to_lang"] || "german"

    search_url = "#{@base_url}/#{from_lang}-#{to_lang}-dictionary/#{URI.encode(query)}"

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
        |> Floki.find("table#r tr")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    cells = Floki.find(row, "td")

    case cells do
      [from_cell, to_cell] ->
        from_text = from_cell |> Floki.text() |> String.trim()
        to_text = to_cell |> Floki.text() |> String.trim()

        if from_text == "" do
          nil
        else
          %SearchResult{
            url: @base_url,
            title: from_text,
            content: to_text,
            engine: "dictzone"
          }
        end

      _ ->
        nil
    end
  end
end
