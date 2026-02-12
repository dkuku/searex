defmodule Searex.Engines.Lingva do
  @moduledoc """
  Lingva translation engine.
  Alternative Google Translate frontend.

  See: https://lingva.ml
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Translation

  @base_url "https://lingva.thedaviddelta.com"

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
