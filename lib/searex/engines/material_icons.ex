defmodule Searex.Engines.MaterialIcons do
  @moduledoc """
  Material Icons search engine.
  Searches for Google Material Design icons.

  See: https://fonts.google.com/icons
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @api_url "https://fonts.google.com/metadata/icons?key=material_symbols&incomplete=true"

  @impl true
  def tags, do: ~w[images icons design]

  @impl true
  def about do
    %Searex.About{
      website: "https://fonts.google.com/icons",
      wikidata_id: "Q107315222",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 50,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    case Req.get(@api_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :query, query)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    # The response starts with ")]}'" which needs to be stripped
    json_body = String.replace_prefix(body, ")]}'", "")

    case Jason.decode(json_body) do
      {:ok, %{"icons" => icons}} ->
        icons
        |> Enum.take(50)
        |> Enum.map(&parse_result/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(icon) do
    name = icon["name"]

    %Image{
      name: name |> String.replace("_", " ") |> String.capitalize(),
      url: "https://fonts.google.com/icons?icon.query=#{name}&selected=Material+Symbols+Outlined:#{name}",
      img_src: "https://fonts.gstatic.com/s/i/short-term/release/materialsymbolsoutlined/#{name}/default/24px.svg",
      thumbnail: "https://fonts.gstatic.com/s/i/short-term/release/materialsymbolsoutlined/#{name}/default/24px.svg",
      engine: "material_icons"
    }
  end
end
