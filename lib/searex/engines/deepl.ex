defmodule Searex.Engines.DeepL do
  @moduledoc """
  DeepL translation engine implementation.

  Provides translation using the DeepL API.
  Requires an API key to function.

  See: https://www.deepl.com/docs-api
  """
  @behaviour Searex.Engine

  alias Searex.EngineConfig
  alias Searex.Http
  alias Searex.Results.Translation

  @default_url "https://api-free.deepl.com/v2/translate"

  @impl true
  def tags, do: ~w[general translate]

  @impl true
  def about do
    %Searex.About{
      website: "https://deepl.com",
      wikidata_id: "Q43968444",
      official_api_documentation: "https://www.deepl.com/docs-api",
      use_official_api: true,
      require_api_key: true,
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
    target_lang = params["to_lang"] || "EN"

    form_data = %{
      "auth_key" => EngineConfig.api_key(:deepl),
      "text" => query,
      "target_lang" => target_lang
    }

    url = EngineConfig.base_url(:deepl, @default_url)
    Http.post_form(url, form_data, engine: :deepl)
  end

  @impl true
  def response(%{"translations" => translations}) when is_list(translations) do
    items = Enum.map(translations, fn t -> Translation.item(t["text"]) end)

    [
      %Translation{
        translations: items,
        engine: "deepl"
      }
    ]
  end

  def response(_), do: []
end
