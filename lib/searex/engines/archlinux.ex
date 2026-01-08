defmodule Searex.Engines.Archlinux do
  @moduledoc """
  Arch Linux Wiki search engine.
  Searches the Arch Linux Wiki.

  See: https://wiki.archlinux.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://wiki.archlinux.org"

  @impl true
  def tags, do: ~w[it linux wiki]

  @impl true
  def about do
    %Searex.About{
      website: "https://wiki.archlinux.org",
      wikidata_id: "Q101445877",
      official_api_documentation: "https://wiki.archlinux.org/api.php",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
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
    query_params =
      URI.encode_query(%{
        "action" => "opensearch",
        "search" => query,
        "limit" => 20,
        "format" => "json"
      })

    search_url = "#{@base_url}/api.php?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response([_query, titles, _descriptions, urls]) when is_list(titles) and is_list(urls) do
    titles
    |> Enum.zip(urls)
    |> Enum.map(fn {title, url} ->
      %SearchResult{
        url: url,
        title: title,
        content: "",
        engine: "archlinux"
      }
    end)
  end

  def response(_), do: []
end
