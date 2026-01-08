defmodule Searex.Engines.Wordnik do
  @moduledoc """
  Wordnik dictionary definitions.
  Searches for word definitions and meanings.

  See: https://www.wordnik.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.wordnik.com"

  @impl true
  def tags, do: ~w[dictionaries define]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.wordnik.com",
      wikidata_id: "Q8034401",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["dictionaries", "define"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/words/#{query}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    {:ok, document} = Floki.parse_document(body)

    document
    |> Floki.find("#define h3.source")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    # Get the following sibling ul with definitions
    definition_list =
      element
      |> Floki.find("following-sibling::ul[1] li")
      |> Enum.map(&extract_definition/1)
      |> Enum.reject(&(&1 == ""))

    _abbr =
      element
      |> Floki.find("abbr")
      |> Floki.text()
      |> String.trim()

    # Get the first definition as main content
    content =
      case definition_list do
        [] -> ""
        [first | _] -> first
      end

    # Get source/title from the h3
    title = Floki.text(element)

    %SearchResult{
      # Would need to extract from context
      url: "",
      title: title,
      content: content,
      engine: "wordnik"
    }
  end

  defp extract_definition(li) do
    abbr_text =
      li
      |> Floki.find("abbr")
      |> Floki.text()
      |> String.trim()

    full_text = li |> Floki.text() |> String.trim()

    if abbr_text != "" and String.starts_with?(full_text, abbr_text) do
      full_text |> String.slice(String.length(abbr_text)..-1) |> String.trim()
    else
      full_text
    end
  end
end
