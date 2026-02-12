defmodule Searex.Engines.Openverse do
  @moduledoc """
  Openverse (formerly Creative Commons) search engine implementation for images
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @base_url "https://api.openverse.org/v1/images/"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    page_size = 20

    query_params = [
      page: page,
      page_size: page_size,
      format: "json",
      q: query
    ]

    search_url = @base_url <> "?" <> URI.encode_query(query_params)

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok,
         %{
           body: body,
           status: 200,
           request_url: search_url
         }}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(Enum.take(results, 1), &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    keywords =
      for tag <- Map.values(hd(result["tags"])), tag != nil, uniq: true do
        tag
      end

    %Image{
      name: result["title"] || "Untitled",
      url: result["foreign_landing_url"],
      thumbnail: result["thumbnail"],
      licenses: [result["license"]],
      keywords: keywords,
      engine: "openverse",
      creators: [{result["creator"], result["creator_url"]}],
      width: result["width"],
      height: result["height"],
      published_date: result["indexed_on"],
      nsfw: result["mature"],
      version: nil,
      metadata: %{},
      score: 0.0,
      positions: []
    }
  end
end
