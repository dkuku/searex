defmodule Searex.Engines.Dokuwiki do
  @moduledoc """
  DokuWiki search engine.
  Searches for content on DokuWiki instances.

  See: https://www.dokuwiki.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def tags, do: ~w[wiki documentation]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.dokuwiki.org/",
      wikidata_id: "Q851864",
      official_api_documentation: "https://www.dokuwiki.org/devel:xmlrpc",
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
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["base_url"] || "http://localhost:8090"

    query_params = URI.encode_query(%{"do" => "search", "id" => query})
    search_url = "#{base_url}/?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :base_url, base_url)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("div.search_quickresult ul li")
        |> Enum.map(fn el -> parse_result(el, "") end)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element, base_url) do
    link = element |> Floki.find("a.wikilink1") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.attribute("title") |> List.first() || link |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: "",
          engine: "dokuwiki"
        }
    end
  end
end
