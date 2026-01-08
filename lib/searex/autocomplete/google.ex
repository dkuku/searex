defmodule Searex.Autocomplete.Google do
  @moduledoc """
  Google autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, locale, timeout) do
    lang = locale |> String.split("-") |> List.first()

    url =
      "https://www.google.com/complete/search?" <>
        URI.encode_query(q: query, client: "gws-wiz", hl: lang, ie: "UTF-8", oe: "UTF-8")

    case Http.get(url, timeout: timeout) do
      {:ok, %{body: body}} when is_binary(body) ->
        parse_response(body)

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp parse_response(body) do
    case Searex.Helpers.JSONP.decode(body) do
      {:ok, [suggestions | _]} when is_list(suggestions) ->
        results =
          for [suggestion | _] <- suggestions,
              is_binary(suggestion),
              do: strip_html(suggestion)

        {:ok, results}

      _ ->
        {:ok, []}
    end
  end

  defp strip_html(text) do
    text
    |> String.replace(~r/<[^>]+>/, "")
    |> URI.decode()
  end
end
