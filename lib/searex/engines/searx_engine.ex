defmodule Searex.Engines.SearxEngine do
  @moduledoc """
  SearXNG engine search.

  Queries SearXNG instances to search across all available engines.
  Uses the SearXNG search API.

  See: https://docs.searxng.org/dev/search_api.html
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  # Default public SearXNG instances
  @instance_urls [
    "https://searx.be",
    "https://searx.org",
    "https://searx.funami.tech"
  ]

  @impl true
  def tags, do: ~w[general web meta]

  @impl true
  def about do
    %Searex.About{
      website: "https://github.com/searxng/searxng",
      wikidata_id: "Q17639196",
      official_api_documentation: "https://docs.searxng.org/dev/search_api.html",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["general", "web"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    # Use round-robin to distribute requests across instances
    instance_index =
      :engine_state
      |> :ets.update_counter(:searx_instance, {1, 0, length(@instance_urls) - 1, 0})
      |> rem(length(@instance_urls))

    instance_url = Enum.at(@instance_urls, instance_index)

    # Update counter for next request
    :ets.update_counter(:engine_state, :searx_instance, 1)

    page = params["pageno"] || 1
    language = params["language"] || "en"
    time_range = params["time_range"]
    category = params["category"] || "general"

    # Build form data for POST request
    form_data = %{
      "q" => query,
      "pageno" => page,
      "language" => language,
      "category" => category,
      "format" => "json"
    }

    # Add time_range if provided
    form_data =
      if time_range do
        Map.put(form_data, "time_range", time_range)
      else
        form_data
      end

    search_url = "#{instance_url}/search"

    case Req.post(url: search_url, form: form_data) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results} = body) do
    # Combine results with answers, infoboxes, and suggestions
    all_results =
      results
      |> extend_with(body, "answers")
      |> extend_with(body, "infoboxes")
      |> Enum.concat(Enum.map(body["suggestions"] || [], fn s -> %{suggestion: s} end))
      |> Enum.concat([%{number_of_results: body["number_of_results"]}])

    Enum.map(all_results, &format_result/1)
  end

  def response(_), do: []

  defp extend_with(results, body, key) do
    Enum.concat(results, body[key] || [])
  end

  defp format_result(%{suggestion: suggestion}) do
    %SearchResult{
      title: "Suggestion: #{suggestion}",
      url: "#suggestion:#{suggestion}",
      content: suggestion,
      engine: "searx_engine",
      suggestion: suggestion
    }
  end

  defp format_result(%{number_of_results: count}) do
    %SearchResult{
      title: "Number of results: #{count}",
      url: "#count",
      content: "Total results: #{count}",
      engine: "searx_engine"
    }
  end

  defp format_result(%{"url" => url, "title" => title, "content" => content} = result) do
    %SearchResult{
      url: url,
      title: title || "",
      content: content || "",
      thumbnail: result["thumbnail"],
      published_date: parse_date(result["publishedDate"]),
      author: result["author"],
      engine: "searx_engine"
    }
  end

  defp format_result(%{"content" => content, "url" => url} = result) do
    %SearchResult{
      url: url,
      title: result["title"] || "",
      content: content,
      engine: "searx_engine"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end

  defp parse_date(_), do: nil
end
