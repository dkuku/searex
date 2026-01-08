defmodule Searex.Engines.Acfun do
  @moduledoc """
  AcFun video search engine.
  Searches for videos on AcFun (Chinese video platform).

  See: https://www.acfun.cn
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.acfun.cn"

  @impl true
  def tags, do: ~w[videos chinese]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.acfun.cn/",
      wikidata_id: "Q3077675",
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

    query_params = URI.encode_query(%{"keyword" => query, "pCursor" => page})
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
    case Regex.scan(~r/bigPipe\.onPageletArrive\((\{.*?\})\);/s, body) do
      [] ->
        []

      matches ->
        Enum.flat_map(matches, fn [_, json_str] ->
          case Jason.decode(json_str) do
            {:ok, %{"html" => html}} when is_binary(html) ->
              parse_html(html)

            _ ->
              []
          end
        end)
    end
  end

  def response(_), do: []

  defp parse_html(html) do
    case Floki.parse_document(html) do
      {:ok, document} ->
        document
        |> Floki.find("div.search-video")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  defp parse_result(element) do
    data_attr = element |> Floki.attribute("data-exposure-log") |> List.first()

    case data_attr && Jason.decode(data_attr) do
      {:ok, data} ->
        content_id = data["content_id"]
        title = data["title"]

        %SearchResult{
          url: "#{@base_url}/v/ac#{content_id}",
          title: title,
          content: "",
          engine: "acfun"
        }

      _ ->
        nil
    end
  end
end
