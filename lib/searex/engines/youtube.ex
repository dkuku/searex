defmodule Searex.Engines.Youtube do
  @moduledoc """
  YouTube video search engine.
  Searches for videos on YouTube.

  See: https://www.youtube.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.youtube.com"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.youtube.com/",
      wikidata_id: "Q866",
      official_api_documentation: "https://developers.google.com/youtube/v3",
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
      categories: ["videos"],
      results_per_page: 20,
      safesearch: true,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"search_query" => query})
    search_url = "#{@base_url}/results?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Regex.run(~r/var ytInitialData = ({.*?});/, body) do
      [_, json_str] ->
        case Jason.decode(json_str) do
          {:ok, data} ->
            parse_initial_data(data)

          _ ->
            []
        end

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_initial_data(data) do
    contents =
      get_in(data, [
        "contents",
        "twoColumnSearchResultsRenderer",
        "primaryContents",
        "sectionListRenderer",
        "contents"
      ]) || []

    contents
    |> Enum.flat_map(fn section ->
      get_in(section, ["itemSectionRenderer", "contents"]) || []
    end)
    |> Enum.map(&parse_video/1)
    |> Enum.reject(&is_nil/1)
  end

  defp parse_video(%{"videoRenderer" => video}) do
    video_id = video["videoId"]
    title = get_in(video, ["title", "runs", Access.at(0), "text"]) || ""

    description_runs = get_in(video, ["detailedMetadataSnippets", Access.at(0), "snippetText", "runs"]) || []
    content = Enum.map_join(description_runs, "", & &1["text"])

    thumbnail = get_in(video, ["thumbnail", "thumbnails", Access.at(-1), "url"])

    %SearchResult{
      url: "#{@base_url}/watch?v=#{video_id}",
      title: title,
      content: content,
      thumbnail: thumbnail,
      engine: "youtube"
    }
  end

  defp parse_video(_), do: nil
end
