defmodule Searex.Engines.DummyOffline do
  @moduledoc """
  Dummy Offline engine that returns mock results without HTTP requests.
  Used for testing and development.
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @impl true
  def about do
    %Searex.About{
      website: nil,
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
      categories: ["test"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def tags, do: ~w[test offline]

  @impl true
  def request(query, _params) do
    # Return a mock response without making HTTP request
    mock_response = %{
      status: 200,
      body: """
      <html>
        <body>
          <div class="result">
            <h3>Mock Result for: #{query}</h3>
            <p>This is a mock search result for testing purposes.</p>
          </div>
        </body>
      </html>
      """,
      request_url: "mock://example.com/search"
    }

    {:ok, mock_response}
  end

  @impl true
  def response(body) when is_binary(body) do
    # Parse the mock HTML and return results
    # In a real engine, this would parse the actual HTML
    [
      %SearchResult{
        title: "Mock Result",
        url: "https://example.com/mock",
        content: "This is a mock search result",
        engine: "dummy_offline"
      }
    ]
  end

  def response(_), do: []
end
