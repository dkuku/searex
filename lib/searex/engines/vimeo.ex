defmodule Searex.Engines.Vimeo do
  @moduledoc """
  Vimeo video search engine.
  Searches for videos on Vimeo.

  See: https://vimeo.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://vimeo.com"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://vimeo.com/",
      wikidata_id: "Q156376",
      official_api_documentation: "http://developer.vimeo.com/api",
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
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/search/page:#{page}?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{body: body}) when is_binary(body) do
    case extract_json_data(body) do
      {:ok, data} ->
        get_in(data, ["filtered", "data"]) || Enum.map([], &parse_result/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp extract_json_data(html) do
    case Regex.run(~r/var data = (.+?);\n/, html) do
      [_, json_str] -> Jason.decode(json_str)
      _ -> {:error, :no_data}
    end
  end

  defp parse_result(result) do
    type = result["type"]
    item = result[type] || %{}
    uri = item["uri"] || ""
    video_id = uri |> String.split("/") |> List.last()
    pictures = item["pictures"] || %{}
    sizes = pictures["sizes"] || []
    thumbnail = sizes |> List.last() |> get_in_safe(["link"])
    published_date = parse_date(item["created_time"])

    %SearchResult{
      url: "#{@base_url}/#{video_id}",
      title: item["name"] || "Untitled",
      content: "",
      thumbnail: thumbnail,
      published_date: published_date,
      engine: "vimeo"
    }
  end

  defp get_in_safe(nil, _), do: nil
  defp get_in_safe(map, keys), do: get_in(map, keys)

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
