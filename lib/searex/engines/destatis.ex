defmodule Searex.Engines.Destatis do
  @moduledoc """
  DeStatis German statistics search engine.
  Searches for statistical data on the German Federal Statistical Office.

  See: https://www.destatis.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.destatis.de"

  @impl true
  def tags, do: ~w[statistics german government]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.destatis.de",
      wikidata_id: nil,
      official_api_documentation: "https://destatis.api.bund.dev/",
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
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "templateQueryString" => query,
        "gtp" => "474_list%3D#{page}"
      })

    search_url = "#{@base_url}/SiteGlobals/Forms/Suche/Expertensuche_Formular.html?#{query_params}"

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
        |> Floki.find("div.c-result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> "/" <> href

        %SearchResult{
          url: url,
          title: title,
          content: content,
          engine: "destatis"
        }
    end
  end
end
