defmodule Searex.Engines.Yandex do
  @moduledoc """
  Yandex search engine.
  Russian search engine.

  See: https://yandex.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://yandex.com"

  @impl true
  def tags, do: ~w[general web russian]

  @impl true
  def about do
    %Searex.About{
      website: "https://yandex.com/",
      wikidata_id: "Q5765",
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
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"text" => query, "p" => page - 1})
    search_url = "#{@base_url}/search/?#{query_params}"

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
        |> Floki.find("li.serp-item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.organic__url") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h2") |> Floki.text() |> String.trim()
        content = element |> Floki.find("div.organic__content-wrapper") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: content,
          engine: "yandex"
        }
    end
  end
end
