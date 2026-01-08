defmodule Searex.Engines.Brave do
  @moduledoc """
  Brave Search engine.
  A privacy-focused search engine by Brave.

  See: https://search.brave.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://search.brave.com"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://search.brave.com/",
      wikidata_id: "Q107355971",
      official_api_documentation: "https://brave.com/search/api/",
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
      results_per_page: 20,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    safesearch =
      case params["safesearch"] do
        true -> "strict"
        false -> "off"
        _ -> "moderate"
      end

    query_params =
      URI.encode_query(%{
        "q" => query,
        "offset" => offset,
        "safesearch" => safesearch,
        "source" => "web"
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
        |> Floki.find("div.snippet")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.result-header") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("span.snippet-title") |> Floki.text() |> String.trim()
        content = element |> Floki.find("p.snippet-description") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img.favicon") |> Floki.attribute("src") |> List.first()

        if title == "" do
          nil
        else
          %SearchResult{
            url: href,
            title: title,
            content: content,
            thumbnail: thumbnail,
            engine: "brave"
          }
        end
    end
  end
end
