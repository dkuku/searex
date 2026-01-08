defmodule Searex.Autocomplete.DuckDuckGo do
  @moduledoc """
  DuckDuckGo autocomplete provider.
  """
  @behaviour Searex.Autocomplete.Behaviour

  alias Searex.Http

  @impl true
  def suggest(query, locale, timeout) do
    lang = locale |> String.split("-") |> List.first()

    url =
      "https://duckduckgo.com/ac/?" <>
        URI.encode_query(q: query, type: "list", kl: "#{lang}-#{lang}")

    with {:ok, response} <- Http.get(url, timeout: timeout),
         {:ok, json} <- JSON.decode(response.body),
         [_, suggestions | _] when is_list(suggestions) <- json do
      {:ok, suggestions}
    end
  end
end
