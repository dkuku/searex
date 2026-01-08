defmodule Searex.Engines.Yahoo do
  @moduledoc """
  Yahoo search engine.
  Yahoo's web search engine.

  See: https://search.yahoo.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://search.yahoo.com"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://search.yahoo.com/",
      wikidata_id: "Q183",
      official_api_documentation: "https://developer.yahoo.com/api/",
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["general"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      if page == 1 do
        URI.encode_query(%{"p" => query, "iscqry" => ""})
      else
        offset = page * 7 + 1
        URI.encode_query(%{"p" => query, "b" => offset, "pz" => 7})
      end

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
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("div.algo")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h3 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = parse_yahoo_url(href)

        if title == "" do
          nil
        else
          %SearchResult{
            url: url,
            title: title,
            content: content,
            engine: "yahoo"
          }
        end
    end
  end

  defp parse_yahoo_url(url) do
    if String.contains?(url, "/RU=") do
      case Regex.run(~r{/RU=([^/]+)/}, url) do
        [_, encoded] -> URI.decode(encoded)
        _ -> url
      end
    else
      url
    end
  end
end
