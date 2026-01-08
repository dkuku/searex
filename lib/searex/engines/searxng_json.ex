defmodule Searex.Engines.SearxngJson do
  @moduledoc """
  SearxNG JSON API implementation
  """

  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @searxng_url "https://gitdeem-searxng.hf.space/search"
  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://docs.searxng.org/",
      wikidata_id: nil,
      official_api_documentation: "https://docs.searxng.org/dev/search_api.html",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["general", "web"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 20
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    headers = [{"Content-Type", "application/json"}]

    query_params =
      Map.merge(
        %{
          "q" => URI.encode(query),
          "format" => "json"
        },
        params
      )

    [url: @searxng_url, params: query_params, headers: headers]
    |> Req.get()
    |> case do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    Enum.map(body["results"], &format_result/1)
  end

  defp format_result(result) do
    %SearchResult{
      title: result["title"],
      url: result["url"],
      content: result["content"],
      engine: "searxng"
    }
  end
end
