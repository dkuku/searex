defmodule Searex.Engines.Rumble do
  @moduledoc """
  Rumble video search engine.
  Searches for videos on Rumble.

  See: https://rumble.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://rumble.com"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://rumble.com/",
      wikidata_id: "Q104765127",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["videos"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{@base_url}/search/video?#{query_params}"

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
        document
        |> Floki.find("li.video-listing-entry")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.video-item--a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3.video-item--title") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img.video-item--img") |> Floki.attribute("src") |> List.first()
        duration = element |> Floki.find("span.video-item--duration") |> Floki.text() |> String.trim()
        views = element |> Floki.find("span.video-item--views") |> Floki.text() |> String.trim()
        author = element |> Floki.find("span.video-item--by-a") |> Floki.text() |> String.trim()

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "Duration: #{duration} | Views: #{views}",
          thumbnail: thumbnail,
          author: author,
          engine: "rumble"
        }
    end
  end
end
