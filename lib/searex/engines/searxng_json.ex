defmodule Searex.Engines.SearxngJson do
  @moduledoc """
  SearxNG JSON API implementation
  """

  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @searxng_url "https://gitdeem-searxng.hf.space/search"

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
