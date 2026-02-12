defmodule Searex.Engines.Mymemory do
  @moduledoc """
  MyMemory translation search engine.
  Searches for translations using MyMemory API.

  See: https://mymemory.translated.net
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.mymemory.translated.net/get"

  @impl true
  def request(query, params \\ %{}) do
    from_lang = params["from_lang"] || "en"
    to_lang = params["to_lang"] || "de"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "langpair" => "#{from_lang}|#{to_lang}"
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"responseData" => data, "matches" => matches}) when is_list(matches) do
    main_result = %SearchResult{
      url: "https://mymemory.translated.net/",
      title: "Translation",
      content: data["translatedText"] || "",
      engine: "mymemory"
    }

    other_results =
      Enum.map(matches, fn match ->
        %SearchResult{
          url: "https://mymemory.translated.net/",
          title: "#{match["source"]} → #{match["target"]}",
          content: match["translation"] || "",
          engine: "mymemory"
        }
      end)

    [main_result | other_results]
  end

  def response(%{"responseData" => data}) do
    [
      %SearchResult{
        url: "https://mymemory.translated.net/",
        title: "Translation",
        content: data["translatedText"] || "",
        engine: "mymemory"
      }
    ]
  end

  def response(_), do: []
end
