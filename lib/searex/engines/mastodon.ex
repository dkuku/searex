defmodule Searex.Engines.Mastodon do
  @moduledoc """
  Mastodon search engine.
  Searches for accounts or hashtags on a Mastodon instance.

  See: https://joinmastodon.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://mastodon.social"

  @impl true
  def request(query, params \\ %{}) do
    mastodon_type = params["type"] || "accounts"

    query_params = URI.encode_query(%{"q" => query, "limit" => 20})
    search_url = "#{@base_url}/api/v2/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :mastodon_type, mastodon_type)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"accounts" => accounts}) when is_list(accounts) do
    Enum.map(accounts, &parse_account/1)
  end

  def response(_), do: []

  defp parse_account(account) do
    published_date = parse_date(account["created_at"])
    content = html_to_text(account["note"] || "")

    %SearchResult{
      url: account["url"],
      title: "#{account["username"]} (#{account["followers_count"]} followers)",
      content: content,
      thumbnail: account["avatar"],
      published_date: published_date,
      engine: "mastodon"
    }
  end

  defp html_to_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} -> Floki.text(doc)
      _ -> html
    end
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case Date.from_iso8601(String.slice(date_string, 0, 10)) do
      {:ok, date} -> date
      _ -> nil
    end
  end
end
