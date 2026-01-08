defmodule Searex.Engines.Mwmbl do
  @moduledoc """
  Mwmbl search engine implementation.

  Mwmbl is a non-profit, ad-free, free-libre and free-lunch search engine with
  a focus on usability and speed.

  See: https://github.com/mwmbl/mwmbl
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.mwmbl.org/api/v1"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://github.com/mwmbl/mwmbl",
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@api_url}/search/?#{URI.encode_query(%{s: query})}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(results) when is_list(results) do
    Enum.map(results, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) when is_map(result) do
    # Handle different possible structures
    title =
      case result["title"] do
        title_list when is_list(title_list) ->
          Enum.map_join(title_list, "", & &1["value"])

        _ ->
          result["title"] || ""
      end

    # Safely get extract value from list
    content =
      case result["extract"] do
        extract_list when is_list(extract_list) ->
          case Enum.at(extract_list, 0) do
            %{"value" => val} -> val
            _ -> ""
          end

        _ ->
          ""
      end

    %SearchResult{
      url: result["url"] || "",
      title: title,
      content: content,
      engine: "mwmbl"
    }
  end
end
