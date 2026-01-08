defmodule Searex.Engines.Loc do
  @moduledoc """
  Library of Congress search engine.
  Searches the Library of Congress digital collections.

  See: https://www.loc.gov
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.loc.gov"

  @impl true
  def tags, do: ~w[images archives history]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.loc.gov",
      wikidata_id: "Q131454",
      official_api_documentation: "https://www.loc.gov/apis/",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "q" => query,
        "fo" => "json",
        "sp" => page
      })

    search_url = "#{@base_url}/search/?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    results
    |> Enum.map(&parse_result/1)
    |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    url = item["url"] || item["id"]
    title = get_title(item["title"])

    if url && title do
      image = get_image(item["image"])
      content = get_description(item["description"])

      %SearchResult{
        url: url,
        title: title,
        content: content,
        thumbnail: image,
        engine: "loc"
      }
    end
  end

  defp get_title(title) when is_binary(title), do: title
  defp get_title([title | _]) when is_binary(title), do: title
  defp get_title(_), do: nil

  defp get_image(nil), do: nil
  defp get_image(%{"url" => url}), do: url
  defp get_image(url) when is_binary(url), do: url
  defp get_image(_), do: nil

  defp get_description(nil), do: ""
  defp get_description(desc) when is_binary(desc), do: String.slice(desc, 0, 300)
  defp get_description([desc | _]) when is_binary(desc), do: String.slice(desc, 0, 300)
  defp get_description(_), do: ""
end
