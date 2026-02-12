defmodule Searex.Engines.Twitter do
  @moduledoc """
  Twitter/X search engine.
  Searches for tweets on Twitter/X.

  See: https://twitter.com
  """
  @behaviour Searex.Engine.Custom

  @base_url "https://twitter.com"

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
