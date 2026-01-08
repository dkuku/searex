defmodule Searex.Engines.Steam do
  @moduledoc """
  Steam store search engine.
  Searches the Steam store for games and applications.

  See: https://store.steampowered.com/
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://store.steampowered.com"

  @impl true
  def tags, do: ~w[games software apps]

  @impl true
  def about do
    %Searex.About{
      website: "https://store.steampowered.com/",
      wikidata_id: "Q337535",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON",
      status: :working
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: [],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"term" => query, "cc" => "us", "l" => "en"})
    search_url = "#{@base_url}/api/storesearch/?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"items" => items}) when is_list(items) do
    Enum.map(items, &format_result/1)
  end

  def response(_), do: []

  defp format_result(item) do
    app_id = item["id"]
    price_data = item["price"] || %{}
    currency = Map.get(price_data, "currency", "USD")
    price = format_price(Map.get(price_data, "final", 0) / 100)

    platforms = item["platforms"] || %{}

    platform_list =
      ["windows", "mac", "linux"]
      |> Enum.reject(fn platform ->
        not Map.get(platforms, platform, false)
      end)
      |> Enum.join(", ")

    content = "Price: #{price} #{currency} | Platforms: #{platform_list}"

    %SearchResult{
      url: "#{@base_url}/app/#{app_id}",
      title: item["name"],
      content: content,
      thumbnail: item["tiny_image"],
      engine: "steam"
    }
  end

  defp format_price(price) when is_number(price) do
    :erlang.float_to_binary(price, decimals: 2)
  end
end
