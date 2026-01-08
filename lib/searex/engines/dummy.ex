defmodule Searex.Engines.Dummy do
  @moduledoc """
  Dummy engine that returns empty results.
  Used for testing purposes.
  """
  @behaviour Searex.Engine

  @impl true
  def about do
    %Searex.About{
      website: nil,
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "empty array"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: [],
      results_per_page: 0,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def tags, do: []

  @impl true
  def request(_query, _params) do
    # Return empty results - no HTTP request needed
    {:error, :not_implemented}
  end

  @impl true
  def response(_body) do
    []
  end
end
