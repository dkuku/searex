defmodule Searex.Engines.Soundcloud do
  @moduledoc """
  SoundCloud music search engine.
  Searches for tracks on SoundCloud.

  See: https://soundcloud.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://soundcloud.com"

  @impl true
  def tags, do: ~w[music audio]

  @impl true
  def about do
    %Searex.About{
      website: "https://soundcloud.com",
      wikidata_id: "Q568769",
      official_api_documentation: "https://developers.soundcloud.com/docs/api/guide",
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
      categories: ["music"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/search/sounds?#{query_params}"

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
        |> Floki.find("li.searchList__item article")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.soundTitle__title") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        author = element |> Floki.find("a.soundTitle__username") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("span.image img") |> Floki.attribute("src") |> List.first()

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "",
          thumbnail: thumbnail,
          author: author,
          engine: "soundcloud"
        }
    end
  end
end
