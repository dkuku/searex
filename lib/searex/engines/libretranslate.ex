defmodule Searex.Engines.Libretranslate do
  @moduledoc """
  LibreTranslate machine translation.
  Free and open source translation API.

  See: https://libretranslate.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Translation

  @api_url "https://libretranslate.com/translate"

  @impl true
  def tags, do: ~w[general translate]

  @impl true
  def about do
    %Searex.About{
      website: "https://libretranslate.com",
      wikidata_id: nil,
      official_api_documentation: "https://libretranslate.com/docs/",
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
      categories: ["general", "translate"],
      results_per_page: 1,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(_query, params \\ %{}) do
    query = params["query"] || ""
    source_lang = params["from_lang"] || ["auto", "auto"]
    target_lang = params["to_lang"] || ["en", "English"]

    body =
      Jason.encode!(%{
        "q" => query,
        "source" => elem(source_lang, 1),
        "target" => elem(target_lang, 1),
        "alternatives" => 3
      })

    case Req.post(url: @api_url, body: body, headers: [{"content-type", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: @api_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"translatedText" => text} = body) do
    alternatives = Map.get(body, "alternatives", [])

    # Main translation + alternatives as separate items
    items = [Translation.item(text, synonyms: alternatives)]

    [
      %Translation{
        translations: items,
        engine: "libretranslate"
      }
    ]
  end

  def response(_), do: []
end
