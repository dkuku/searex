defmodule Searex.Engines.Mdn do
  @moduledoc """
  MDN Web Docs search engine.
  Searches Mozilla Developer Network documentation.

  See: https://developer.mozilla.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://developer.mozilla.org/api/v1/search"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    locale = params["locale"] || "en-US"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "locale" => locale
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"documents" => documents}) when is_list(documents) do
    Enum.map(documents, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    %SearchResult{
      url: "https://developer.mozilla.org#{doc["mdn_url"]}",
      title: doc["title"],
      content: doc["summary"] || "",
      engine: "mdn"
    }
  end
end
