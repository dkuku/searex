defmodule Searex.Engines.Lingva do
  @moduledoc """
  Lingva translation engine.
  Alternative Google Translate frontend.

  See: https://lingva.ml
  """
  @behaviour Searex.Engine

  alias Searex.Results.Translation

  @base_url "https://lingva.thedaviddelta.com"

  @impl true
  def tags, do: ~w[translate]

  @impl true
  def about do
    %Searex.About{
      website: "https://lingva.ml",
      wikidata_id: nil,
      official_api_documentation: "https://github.com/thedaviddelta/lingva-translate#public-apis",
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
      categories: ["translate"],
      results_per_page: 1,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    from_lang = params["from_lang"] || "en"
    to_lang = params["to_lang"] || "de"

    search_url = "#{@base_url}/api/v1/#{from_lang}/#{to_lang}/#{URI.encode(query)}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"translation" => translation}) when is_binary(translation) do
    [
      %Translation{
        translations: [Translation.item(translation)],
        engine: "lingva"
      }
    ]
  end

  def response(_), do: []
end
