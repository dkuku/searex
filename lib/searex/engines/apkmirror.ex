defmodule Searex.Engines.ApkMirror do
  @moduledoc """
  APKMirror APK search engine.
  Searches for Android APK files on apkmirror.com.

  See: https://www.apkmirror.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.apkmirror.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query = URI.encode(query)
    # search_url = "#{@base_url}/?post_type=app_release&searchtype=apk&page=#{page}&s=#{query}"

    params = [
      post_type: "app_release",
      searchtype: "apk",
      page: page,
      s: query
    ]

    headers = [
      # Only accept gzip/deflate, not br (brotli)
      {"accept-encoding", "gzip, deflate"}
    ]

    case Req.get(url: @base_url, params: params, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(res) do
    res.body
    |> LazyHTML.from_document()
    |> LazyHTML.query("div#content div.listWidget > div > div.appRow")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    link = LazyHTML.query(element, "h5 a")

    url =
      link
      |> LazyHTML.attribute("href")
      |> then(&"#{@base_url}#{&1}#downloads")

    title = LazyHTML.text(link)

    thumbnail =
      element
      |> LazyHTML.query("img")
      |> LazyHTML.attribute("src")
      |> then(&"#{@base_url}#{&1}")

    %SearchResult{
      url: url,
      title: title,
      content: "",
      thumbnail: thumbnail,
      engine: "apkmirror"
    }
  end
end
