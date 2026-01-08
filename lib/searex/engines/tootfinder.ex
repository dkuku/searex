defmodule Searex.Engines.Tootfinder do
  @moduledoc """
  Tootfinder search engine.
  Searches for Mastodon posts via Tootfinder.

  See: https://www.tootfinder.ch
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.tootfinder.ch"

  @impl true
  def tags, do: ~w[social mastodon fediverse]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.tootfinder.ch",
      wikidata_id: nil,
      official_api_documentation: "https://wiki.tootfinder.ch/index.php?name=the-tootfinder-rest-api",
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
      categories: ["social media"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/rest/api/search/#{URI.encode(query)}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    json_str = extract_json_line(body)

    case Jason.decode(json_str) do
      {:ok, results} when is_list(results) ->
        Enum.map(results, &parse_result/1)

      _ ->
        []
    end
  end

  def response(results) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp extract_json_line(text) do
    text
    |> String.split("\n")
    |> Enum.find("[]", &String.starts_with?(&1, "[{"))
  end

  defp parse_result(result) do
    thumbnail = find_thumbnail(result["media_attachments"] || [])
    content = html_to_text(result["content"] || "")

    title =
      case get_in(result, ["card", "title"]) do
        nil -> String.slice(content, 0, 75)
        t -> t
      end

    published_date = parse_date(result["created_at"])

    %SearchResult{
      url: result["url"],
      title: title,
      content: content,
      thumbnail: thumbnail,
      published_date: published_date,
      engine: "tootfinder"
    }
  end

  defp find_thumbnail(attachments) do
    attachments
    |> Enum.filter(fn a -> a["type"] == "image" end)
    |> Enum.map(fn a -> a["preview_url"] end)
    |> List.first()
  end

  defp html_to_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} -> Floki.text(doc)
      _ -> html
    end
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case NaiveDateTime.from_iso8601(date_string) do
      {:ok, datetime} -> datetime
      _ -> parse_custom_date(date_string)
    end
  end

  defp parse_custom_date(date_string) do
    case Regex.run(~r/(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})/, date_string) do
      [_, y, m, d, h, min, s] ->
        NaiveDateTime.new!(
          String.to_integer(y),
          String.to_integer(m),
          String.to_integer(d),
          String.to_integer(h),
          String.to_integer(min),
          String.to_integer(s)
        )

      _ ->
        nil
    end
  end
end
