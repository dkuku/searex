defmodule Searex.Engines.Pubmed do
  @moduledoc """
  PubMed search engine.
  Searches for biomedical literature on PubMed.

  See: https://pubmed.ncbi.nlm.nih.gov
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
  @pubmed_url "https://pubmed.ncbi.nlm.nih.gov"

  @impl true
  def tags, do: ~w[science publications medical]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.ncbi.nlm.nih.gov/pubmed/",
      wikidata_id: "Q1540899",
      official_api_documentation: "https://www.ncbi.nlm.nih.gov/home/develop/api/",
      use_official_api: true,
      require_api_key: false,
      results: "XML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["science"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "db" => "pubmed",
        "term" => query,
        "retstart" => offset,
        "retmax" => 10,
        "retmode" => "json"
      })

    search_url = "#{@base_url}/esearch.fcgi?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"esearchresult" => %{"idlist" => ids}}) when is_list(ids) and length(ids) > 0 do
    Enum.map(ids, fn id ->
      %SearchResult{
        url: "#{@pubmed_url}/#{id}",
        title: "PubMed Article #{id}",
        content: "PMID: #{id}",
        engine: "pubmed"
      }
    end)
  end

  def response(_), do: []
end
