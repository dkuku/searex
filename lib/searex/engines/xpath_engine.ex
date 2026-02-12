defmodule Searex.Engines.XpathEngine do
  @moduledoc """
  Generic XPath-based search engine stub.
  Actual XPath engines are configured via YAML and use
  Searex.Engines.Generic.XpathEngine or HtmlEngine.
  Metadata comes from priv/engines.yml.
  """
  @behaviour Searex.Engine.Custom

  @impl true
  def request(query, params \\ %{}) do
    search_url = params["search_url"] || ""
    page = params["pageno"] || 1

    url =
      search_url
      |> String.replace("{query}", URI.encode(query))
      |> String.replace("{pageno}", to_string(page))

    case Req.get(url) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :params, params)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(_body), do: []
end
