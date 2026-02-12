defmodule Searex.Engines.Archlinux do
  @moduledoc """
  Arch Linux Wiki search engine.
  Searches the Arch Linux Wiki.

  See: https://wiki.archlinux.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://wiki.archlinux.org"

  @impl true
  def request(query, _params \\ %{}) do
    query_params =
      URI.encode_query(%{
        "action" => "opensearch",
        "search" => query,
        "limit" => 20,
        "format" => "json"
      })

    search_url = "#{@base_url}/api.php?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response([_query, titles, _descriptions, urls]) when is_list(titles) and is_list(urls) do
    titles
    |> Enum.zip(urls)
    |> Enum.map(fn {title, url} ->
      %SearchResult{
        url: url,
        title: title,
        content: "",
        engine: "archlinux"
      }
    end)
  end

  def response(_), do: []
end
