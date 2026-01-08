defmodule Searex.Engines.Odysee do
  @moduledoc """
  Odysee video search engine.
  Searches for videos on Odysee (LBRY).

  See: https://odysee.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://lighthouse.odysee.tv/search"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://odysee.com/",
      wikidata_id: "Q102046570",
      official_api_documentation: "https://lbry.tech/",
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
      categories: ["videos"],
      results_per_page: 20,
      safesearch: true,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20
    nsfw = if params["safesearch"], do: "false", else: "true"

    query_params =
      URI.encode_query(%{
        "s" => query,
        "size" => 20,
        "from" => offset,
        "nsfw" => nsfw,
        "mediaType" => "video"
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
  def response(results) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    claim_id = item["claimId"]
    name = item["name"]
    channel = item["channel"]

    url = "https://odysee.com/#{name}:#{claim_id}"
    title = item["title"] || name
    thumbnail = item["thumbnail_url"]
    duration = format_duration(item["duration"])

    %SearchResult{
      url: url,
      title: title,
      content: item["description"] || "",
      thumbnail: thumbnail,
      author: channel,
      length: duration,
      engine: "odysee"
    }
  end

  defp format_duration(nil), do: nil

  defp format_duration(seconds) when is_number(seconds) do
    hours = div(trunc(seconds), 3600)
    minutes = div(rem(trunc(seconds), 3600), 60)
    secs = rem(trunc(seconds), 60)

    if hours > 0 do
      "#{hours}:#{String.pad_leading("#{minutes}", 2, "0")}:#{String.pad_leading("#{secs}", 2, "0")}"
    else
      "#{minutes}:#{String.pad_leading("#{secs}", 2, "0")}"
    end
  end

  defp format_duration(_), do: nil
end
