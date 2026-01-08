defmodule Searex.Engines.Bandcamp do
  @moduledoc """
  Bandcamp music search engine.
  Searches for music on Bandcamp.

  See: https://bandcamp.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://bandcamp.com"

  @impl true
  def tags, do: ~w[music audio]

  @impl true
  def about do
    %Searex.About{
      website: "https://bandcamp.com/",
      wikidata_id: "Q545966",
      official_api_documentation: "https://bandcamp.com/developer",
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
      categories: ["music"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/search?#{query_params}&page=#{page}"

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
        |> Floki.find("li.searchresult")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("div.itemurl a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        url = link |> Floki.text() |> String.trim()
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("div.heading a") |> Floki.text() |> String.trim()
        content = element |> Floki.find("div.subhead") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("div.art img") |> Floki.attribute("src") |> List.first()

        date_text = element |> Floki.find("div.released") |> Floki.text() |> String.trim()
        published_date = parse_release_date(date_text)

        item_type = element |> Floki.find("div.itemtype") |> Floki.text() |> String.trim() |> String.downcase()
        result_id = extract_result_id(href)
        iframe_src = build_iframe_src(item_type, result_id)

        %SearchResult{
          url: url,
          title: title,
          content: content,
          thumbnail: thumbnail,
          published_date: published_date,
          engine: "bandcamp",
          metadata: iframe_src
        }
    end
  end

  defp extract_result_id(href) do
    uri = URI.parse(href)
    query = URI.decode_query(uri.query || "")
    query["search_item_id"]
  end

  defp build_iframe_src(item_type, result_id) when result_id != nil do
    type =
      case item_type do
        "album" -> "album"
        "track" -> "track"
        _ -> nil
      end

    if type do
      "https://bandcamp.com/EmbeddedPlayer/#{type}=#{result_id}/size=large/bgcol=000/linkcol=fff/artwork=small"
    end
  end

  defp build_iframe_src(_, _), do: nil

  defp parse_release_date(text) do
    cleaned = String.replace(text, ~r/released\s*/i, "")

    case Date.from_iso8601(cleaned) do
      {:ok, date} -> date
      _ -> nil
    end
  end
end
