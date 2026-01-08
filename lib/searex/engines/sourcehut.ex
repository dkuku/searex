defmodule Searex.Engines.Sourcehut do
  @moduledoc """
  SourceHut code hosting search engine.
  Searches for repositories on SourceHut.

  See: https://sr.ht
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://sr.ht"

  @impl true
  def tags, do: ~w[it code git]

  @impl true
  def about do
    %Searex.About{
      website: "https://sr.ht/",
      wikidata_id: "Q65399854",
      official_api_documentation: "https://man.sr.ht/",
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
      categories: ["it"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"search" => query, "page" => page})
    search_url = "#{@base_url}/projects?#{query_params}"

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
        |> Floki.find("div.project-list div.event")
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

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: content,
          engine: "sourcehut"
        }
    end
  end
end
