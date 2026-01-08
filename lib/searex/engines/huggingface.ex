defmodule Searex.Engines.Huggingface do
  @moduledoc """
  Hugging Face search engine.
  Searches for ML models, datasets, and spaces on Hugging Face.

  See: https://huggingface.co
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://huggingface.co"

  @impl true
  def tags, do: ~w[it ai ml models]

  @impl true
  def about do
    %Searex.About{
      website: "https://huggingface.co/",
      wikidata_id: "Q108943604",
      official_api_documentation: "https://huggingface.co/docs/hub/en/api",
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
      categories: ["it"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    endpoint = params["endpoint"] || "models"

    query_params =
      URI.encode_query(%{
        "search" => query,
        "direction" => -1
      })

    search_url = "#{@base_url}/api/#{endpoint}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :endpoint, endpoint)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(data) when is_list(data) do
    Enum.map(data, &parse_result(&1, "models"))
  end

  def response(_), do: []

  defp parse_result(entry, endpoint) do
    url =
      if endpoint == "models" do
        "#{@base_url}/#{entry["id"]}"
      else
        "#{@base_url}/#{endpoint}/#{entry["id"]}"
      end

    published_date = parse_date(entry["createdAt"])

    contents = build_content(entry)

    %SearchResult{
      url: url,
      title: entry["id"],
      content: contents,
      published_date: published_date,
      engine: "huggingface",
      metadata: "Downloads: #{entry["downloads"] || 0} | Likes: #{entry["likes"] || 0}"
    }
  end

  defp build_content(entry) do
    parts = []

    parts =
      if entry["likes"] do
        parts ++ ["Likes: #{entry["likes"]}"]
      else
        parts
      end

    parts =
      if entry["downloads"] do
        parts ++ ["Downloads: #{entry["downloads"]}"]
      else
        parts
      end

    parts =
      if entry["tags"] && length(entry["tags"]) > 0 do
        parts ++ ["Tags: #{Enum.join(entry["tags"], ", ")}"]
      else
        parts
      end

    Enum.join(parts, " | ")
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
