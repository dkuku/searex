defmodule Searex.Engines.Cppreference do
  @moduledoc """
  C++ Reference search engine.
  Searches for C++ documentation on cppreference.com.

  See: https://en.cppreference.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://en.cppreference.com"

  @impl true
  def tags, do: ~w[it programming cpp documentation]

  @impl true
  def about do
    %Searex.About{
      website: "https://en.cppreference.com/",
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
      categories: ["it"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/mwiki/index.php?title=Special%3ASearch&search=#{URI.encode(query)}"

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
        |> Floki.find("div.mw-search-result-heading")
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

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "",
          engine: "cppreference"
        }
    end
  end
end
