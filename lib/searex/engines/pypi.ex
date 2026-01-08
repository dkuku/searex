defmodule Searex.Engines.PyPI do
  @moduledoc """
  PyPI (Python Package Index) search engine.
  Parses HTML search results from pypi.org.
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://pypi.org"
  @search_url @base_url <> "/search/?{query}"

  @impl true
  def about do
    %Searex.About{
      website: "https://pypi.org",
      wikidata_id: "Q2984686",
      official_api_documentation: "https://warehouse.readthedocs.io/api-reference/index.html",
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
      categories: ["it", "packages"],
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def tags, do: ~w[packages python pypi]

  @impl true
  def request(query, params \\ %{}) do
    query_params = %{
      "q" => query,
      "page" => Map.get(params, "pageno", 1)
    }

    url = String.replace(@search_url, "{query}", URI.encode_query(query_params))

    [
      url: url,
      headers: [{"accept", "text/html"}]
    ]
    |> Req.get()
    |> case do
      {:ok, %{status: 200, body: _body} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"_html" => html}) do
    response(%{body: html})
  end

  def response(%{body: html}) when is_binary(html) do
    html
    |> Floki.parse_document!()
    |> parse_results()
  end

  def response(_), do: []

  defp parse_results(html) do
    html
    |> Floki.find("a.package-snippet")
    |> Enum.map(&parse_package/1)
  end

  defp parse_package(element) do
    name =
      element
      |> Floki.find("span.package-snippet__name")
      |> Floki.text()

    href =
      element
      |> Floki.find("a.package-snippet")
      |> Floki.attribute("href")
      |> List.first()
      |> then(&if &1, do: @base_url <> &1)

    version =
      element
      |> Floki.find("span.package-snippet__version")
      |> Floki.text()

    published_date =
      element
      |> Floki.find("time.package-snippet__created")
      |> Floki.attribute("datetime")
      |> List.first()
      |> parse_datetime()

    description =
      element
      |> Floki.find("p.package-snippet__description")
      |> Floki.text()

    %SearchResult{
      title: name,
      url: href,
      content: description,
      author: nil,
      published_date: published_date,
      metadata: "Version: #{version}",
      engine: "pypi"
    }
  end

  defp parse_datetime(nil), do: nil

  defp parse_datetime(datetime_string) do
    case DateTime.from_iso8601(datetime_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
