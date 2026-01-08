defmodule Searex.Engines.Imgur do
  @moduledoc """
  Imgur image search engine.
  Searches for images on Imgur.

  See: https://imgur.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://imgur.com"

  @impl true
  def tags, do: ~w[images memes]

  @impl true
  def about do
    %Searex.About{
      website: "https://imgur.com",
      wikidata_id: "Q355022",
      official_api_documentation: "https://apidocs.imgur.com/",
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["images"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = (params["pageno"] || 1) - 1
    time_range = params["time_range"] || "all"

    query_params = URI.encode_query(%{"q" => query, "qs" => "thumbs", "p" => page})
    search_url = "#{@base_url}/search/score/#{time_range}?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{body: body}) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("div.cards div.post")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    with link when not is_nil(link) <- element |> Floki.attribute("a", "href") |> List.first(),
         title = element |> Floki.attribute("a img", "alt") |> List.first() || "Untitled",
         thumbnail when not is_nil(thumbnail) <- element |> Floki.attribute("a img", "src") |> List.first(),
         true <- String.length(thumbnail) >= 25 do
      img_src = String.replace(thumbnail, "b.", ".")

      %Image{
        name: title,
        url: @base_url <> link,
        img_src: img_src,
        thumbnail: thumbnail,
        licenses: [],
        engine: "imgur"
      }
    else
      _ -> nil
    end
  end
end
