defmodule Searex.Engines.GooglePlay do
  @moduledoc """
  Google Play Store search engine.
  Searches for apps on Google Play.

  See: https://play.google.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://play.google.com"

  @impl true
  def tags, do: ~w[apps android]

  @impl true
  def about do
    %Searex.About{
      website: "https://play.google.com/",
      wikidata_id: "Q79576",
      official_api_documentation: nil,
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
      categories: ["apps"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    category = params["category"] || "apps"

    query_params = URI.encode_query(%{"q" => query, "c" => category})
    search_url = "#{@base_url}/store/search?#{query_params}"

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
        |> Floki.find("div[data-g-id]")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("span.DdYX5") |> Floki.text() |> String.trim()

        if title == "" do
          nil
        else
          thumbnail = element |> Floki.find("img") |> Floki.attribute("src") |> List.first()

          url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

          %SearchResult{
            url: url,
            title: title,
            content: "",
            thumbnail: thumbnail,
            engine: "google_play"
          }
        end
    end
  end
end
