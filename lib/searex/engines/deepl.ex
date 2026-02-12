defmodule Searex.Engines.DeepL do
  @moduledoc """
  DeepL translation engine.
  Requires API key. Metadata comes from priv/engines.yml.
  """
  @behaviour Searex.Engine.Custom

  alias Searex.EngineConfig
  alias Searex.Http
  alias Searex.Results.Translation

  @default_url "https://api-free.deepl.com/v2/translate"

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
