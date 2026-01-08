defmodule Searex.Engines.Twitter do
  @moduledoc """
  Twitter/X search engine.
  Searches for tweets on Twitter/X.

  See: https://twitter.com
  """
  @behaviour Searex.Engine

  @base_url "https://twitter.com"

  @impl true
  def tags, do: ~w[social news]

  @impl true
  def about do
    %Searex.About{
      website: "https://twitter.com/",
      wikidata_id: "Q918",
      official_api_documentation: "https://developer.twitter.com/en/docs",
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
      categories: ["social media"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query, "f" => "live"})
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
    # Twitter requires JavaScript to render search results
    # This is a placeholder that returns empty results
    []
  end

  def response(_), do: []
end
