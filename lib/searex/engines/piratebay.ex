defmodule Searex.Engines.Piratebay do
  @moduledoc """
  The Pirate Bay torrent search engine.
  Searches for torrents on The Pirate Bay.

  See: https://thepiratebay.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://thepiratebay.org"
  @api_url "https://apibay.org"

  @trackers [
    "udp://tracker.coppersurfer.tk:6969/announce",
    "udp://tracker.opentrackr.org:1337",
    "udp://tracker.leechers-paradise.org:6969/announce"
  ]

  @impl true
  def tags, do: ~w[files torrents]

  @impl true
  def about do
    %Searex.About{
      website: "https://thepiratebay.org",
      wikidata_id: "Q22663",
      official_api_documentation: "https://apibay.org/",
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
      categories: ["files"],
      results_per_page: 100,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    category = params["category"] || "0"
    search_url = "#{@api_url}/q.php?q=#{URI.encode(query)}&cat=#{category}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(results) when is_list(results) do
    case results do
      [%{"name" => "No results returned"} | _] ->
        []

      _ ->
        results
        |> Enum.map(&parse_result/1)
        |> Enum.sort_by(& &1.metadata, :desc)
    end
  end

  def response(_), do: []

  defp parse_result(item) do
    # info_hash = item["info_hash"]
    name = item["name"]
    # trackers_str = Enum.join(@trackers, "&tr=")
    #    magnet = "magnet:?xt=urn:btih:#{info_hash}&dn=#{URI.encode(name)}&tr=#{trackers_str}"

    seeds = parse_int(item["seeders"])
    leeches = parse_int(item["leechers"])
    size = humanize_bytes(parse_int(item["size"]))

    published_date = parse_unix_timestamp(item["added"])

    %SearchResult{
      url: "#{@base_url}/description.php?id=#{item["id"]}",
      title: name,
      content: "Size: #{size} | Seeds: #{seeds} | Leeches: #{leeches}",
      published_date: published_date,
      engine: "piratebay",
      metadata: seeds
    }
  end

  defp parse_int(val) when is_binary(val), do: String.to_integer(val)
  defp parse_int(val) when is_integer(val), do: val
  defp parse_int(_), do: 0

  defp parse_unix_timestamp(nil), do: nil

  defp parse_unix_timestamp(ts) when is_binary(ts),
    do: parse_unix_timestamp(String.to_integer(ts))

  defp parse_unix_timestamp(ts) when is_integer(ts) do
    DateTime.from_unix!(ts)
  end

  defp humanize_bytes(bytes) when bytes < 1024, do: "#{bytes} B"
  defp humanize_bytes(bytes) when bytes < 1024 * 1024, do: "#{Float.round(bytes / 1024, 1)} KB"

  defp humanize_bytes(bytes) when bytes < 1024 * 1024 * 1024,
    do: "#{Float.round(bytes / (1024 * 1024), 1)} MB"

  defp humanize_bytes(bytes), do: "#{Float.round(bytes / (1024 * 1024 * 1024), 2)} GB"
end
