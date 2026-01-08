defmodule Searex.Engines.MullvadLeta do
  @moduledoc """
  Mullvad Leta search engine proxy.
  Searches via Mullvad VPN's Leta service (requires Mullvad VPN).

  See: https://leta.mullvad.net
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://leta.mullvad.net"

  @impl true
  def tags, do: ~w[general web privacy]

  @impl true
  def about do
    %Searex.About{
      website: "https://leta.mullvad.net",
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    engine = params["leta_engine"] || "google"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "p" => page,
        "e" => engine
      })

    search_url = "#{@base_url}/?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("div.result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.result-title") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p.result-snippet") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: content,
          engine: "mullvad_leta"
        }
    end
  end
end
