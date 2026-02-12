defmodule Searex.Engines.Unsplash do
  @moduledoc """
  Unsplash photo search.
  Searches for high-quality photos from Unsplash.

  See: https://unsplash.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @base_url "https://unsplash.com"
  @api_url "#{@base_url}/napi/search/photos"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"query" => query, "page" => page, "per_page" => 20})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    case Jason.decode(body) do
      {:ok, %{"results" => results}} when is_list(results) ->
        Enum.map(results, &format_result/1)

      _ ->
        []
    end
  end

  defp format_result(result) do
    urls = result["urls"] || %{}
    links = result["links"] || %{}

    %Image{
      name: result["alt_description"] || "Untitled",
      url: clean_url(links["html"]),
      thumbnail: clean_url(Map.get(urls, "thumb")),
      licenses: ["Unsplash License"],
      version: nil,
      published_date: nil,
      creators: nil,
      keywords: [],
      engine: "unsplash",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: nil
    }
  end

  defp clean_url(url) when is_binary(url) do
    # Remove tracking parameters like ixid
    url
    |> String.replace(~r/\?ixid=[^&]*/, "", global: false)
    |> String.replace(~r/&ixid=[^&]*/, "")
    |> String.trim("?")
  end

  defp clean_url(_), do: nil
end
