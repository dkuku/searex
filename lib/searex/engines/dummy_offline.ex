defmodule Searex.Engines.DummyOffline do
  @moduledoc """
  Dummy Offline engine that returns mock results without HTTP requests.
  Used for testing and development.
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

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
