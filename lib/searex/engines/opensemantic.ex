defmodule Searex.Engines.Opensemantic do
  @moduledoc """
  Open Semantic Search engine implementation
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "http://localhost:8983/solr/opensemanticsearch/"

  @impl true
  def tags, do: ~w[files documents search]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.opensemanticsearch.org/",
      wikidata_id: nil,
      official_api_documentation: "https://www.opensemanticsearch.org/dev",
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
      categories: ["files"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = @base_url <> "query?q=" <> URI.encode(query)

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok,
         %{
           body: body,
           status: 200,
           request_url: search_url
         }}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"response" => %{"docs" => docs}}) when is_list(docs) do
    docs
    |> Enum.map(&format_result/1)
    |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp format_result(doc) do
    with url when is_binary(url) <- doc["id"],
         title when is_binary(title) <- doc["title_txt_txt_en"] do
      %SearchResult{
        url: url,
        title: title,
        content: extract_content(doc),
        published_date: parse_date(doc["file_modified_dt"]),
        engine: "opensemantic"
      }
    else
      _ -> nil
    end
  end

  defp extract_content(%{"content_txt" => [content | _]}) when is_binary(content), do: content
  defp extract_content(%{"content_txt" => content}) when is_binary(content), do: content
  defp extract_content(_), do: ""

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      {:error, _} -> nil
    end
  end

  defp parse_date(_), do: nil
end
