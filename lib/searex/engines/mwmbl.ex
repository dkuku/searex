defmodule Searex.Engines.Mwmbl do
  @moduledoc """
  Mwmbl search engine implementation.

  Mwmbl is a non-profit, ad-free, free-libre and free-lunch search engine with
  a focus on usability and speed.

  See: https://github.com/mwmbl/mwmbl
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.mwmbl.org/api/v1"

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
