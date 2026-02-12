defmodule Searex.Engines.Stract do
  @moduledoc """
  Stract search engine.
  Independent open source search engine.

  See: https://stract.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://stract.com/beta/api/search"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    region = params["region"] || "All"

    body =
      Jason.encode!(%{
        "query" => query,
        "page" => page - 1,
        "selectedRegion" => region
      })

    headers = [
      {"accept", "application/json"},
      {"content-type", "application/json"}
    ]

    case Req.post(@api_url, body: body, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"webpages" => webpages}) when is_list(webpages) do
    Enum.map(webpages, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(result) do
    content =
      case result["snippet"] do
        %{"text" => %{"fragments" => fragments}} when is_list(fragments) ->
          Enum.map_join(fragments, "", & &1["text"])

        _ ->
          ""
      end

    %SearchResult{
      url: result["url"],
      title: result["title"],
      content: content,
      engine: "stract"
    }
  end
end
