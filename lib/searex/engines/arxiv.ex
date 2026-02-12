defmodule Searex.Engines.Arxiv do
  @moduledoc """
  arXiv search engine - scientific preprints.
  Uses xmerl for XML parsing with custom author extraction.
  Metadata (tags, about, config) comes from priv/engines.yml.
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://export.arxiv.org/api/query"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "search_query" => "all:#{query}",
        "start" => offset,
        "max_results" => 10
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/xml"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case :xmerl_scan.string(String.to_charlist(body), [{:namespace_conformant, true}]) do
      {xml, _} ->
        parse_entries(xml)

      _ ->
        []
    end
  rescue
    _ -> []
  end

  def response(_), do: []

  defp parse_entries(xml) do
    entries = :xmerl_xpath.string(~c"//entry", xml)

    Enum.map(entries, fn entry ->
      title = get_text(entry, ~c"./title/text()")
      id = get_text(entry, ~c"./id/text()")
      summary = get_text(entry, ~c"./summary/text()")
      authors = get_authors(entry)
      published = get_text(entry, ~c"./published/text()")

      published_date = parse_date(published)

      %SearchResult{
        url: id,
        title: String.trim(title),
        content: summary |> String.trim() |> String.slice(0, 500),
        author: authors,
        published_date: published_date,
        engine: "arxiv"
      }
    end)
  end

  defp get_text(xml, xpath) do
    case :xmerl_xpath.string(String.to_charlist(xpath), xml) do
      [{:xmlText, _, _, _, text, _} | _] -> List.to_string(text)
      _ -> ""
    end
  end

  defp get_authors(entry) do
    author_nodes = :xmerl_xpath.string(~c"./author/name/text()", entry)

    Enum.map_join(author_nodes, ", ", fn {:xmlText, _, _, _, text, _} -> List.to_string(text) end)
  end

  defp parse_date(""), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
