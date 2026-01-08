defmodule Searex.Engines.FindThatMeme do
  @moduledoc """
  FindThatMeme meme image search.
  Searches for meme images.

  See: https://findthatmeme.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @api_url "https://findthatmeme.com/api/v1/search"

  @impl true
  def tags, do: ~w[images memes]

  @impl true
  def about do
    %Searex.About{
      website: "https://findthatmeme.com",
      wikidata_id: nil,
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 50,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 50

    body = Jason.encode!(%{"search" => query, "offset" => offset})

    case Req.post(url: @api_url, body: body, headers: [{"content-type", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: @api_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(items) when is_list(items) do
    Enum.map(items, &format_result/1)
  end

  def response(_), do: []

  defp format_result(item) do
    image_path = item["image_path"]
    thumbnail = item["thumbnail"]

    img_url = "https://s3.thehackerblog.com/findthatmeme/#{image_path}"
    thumb_url = "https://s3.thehackerblog.com/findthatmeme/thumb/#{thumbnail}"

    url = item["source_page_url"]
    is_image = item["type"] == "IMAGE"

    %Image{
      name: item["source_site"] || "Meme",
      url: url,
      thumbnail: if(is_image, do: img_url, else: thumb_url),
      licenses: [],
      version: nil,
      published_date: parse_date(item["updated_at"]),
      creators: nil,
      keywords: [],
      engine: "findthatmeme",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: "Size: #{item["meme_file_size"]} bytes"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    date_part = date_string |> String.split("T") |> List.first()

    case DateTime.from_iso8601(date_part <> "T00:00:00Z") do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
