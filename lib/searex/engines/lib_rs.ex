defmodule Searex.Engines.LibRs do
  @moduledoc """
  lib.rs search engine.
  Searches for Rust crates on lib.rs.

  See: https://lib.rs
  """
  @behaviour Searex.Engine

  alias Searex.Results.Package

  @base_url "https://lib.rs"

  @impl true
  def tags, do: ~w[it packages rust]

  @impl true
  def about do
    %Searex.About{
      website: "https://lib.rs",
      wikidata_id: "Q113486010",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["it", "packages"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/search?q=#{URI.encode_www_form(query)}"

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
        |> Floki.find("main div ol li a")
        |> Enum.map(&parse_result/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    href = element |> Floki.attribute("href") |> List.first() || ""
    title = element |> Floki.find("div.h h4") |> Floki.text() |> String.trim()
    content = element |> Floki.find("div.h p") |> Floki.text() |> String.trim()
    version = element |> Floki.find("div.meta span.version") |> Floki.text() |> String.trim()
    downloads = element |> Floki.find("div.meta span.downloads") |> Floki.text() |> String.trim()

    keywords =
      element
      |> Floki.find("div.meta span.k")
      |> Enum.map(&Floki.text/1)
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))

    %Package{
      name: title,
      url: @base_url <> href,
      description: content,
      version: version,
      keywords: keywords,
      repository: downloads
    }
  end
end
