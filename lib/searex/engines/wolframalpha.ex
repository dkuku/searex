defmodule Searex.Engines.Wolframalpha do
  @moduledoc """
  Wolfram|Alpha computational knowledge engine.
  Searches for answers on Wolfram|Alpha.

  See: https://www.wolframalpha.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.wolframalpha.com"

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"i" => query})
    search_url = "#{@base_url}/input/?#{query_params}"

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
        results = document |> Floki.find("div.pod") |> Enum.take(3)

        if Enum.empty?(results) do
          []
        else
          [
            %SearchResult{
              url: @base_url,
              title: "Wolfram|Alpha Result",
              content: "Computational knowledge engine result",
              engine: "wolframalpha"
            }
          ]
        end

      _ ->
        []
    end
  end

  def response(_), do: []
end
