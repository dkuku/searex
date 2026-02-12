defmodule Searex.Engines.Metacpan do
  @moduledoc """
  MetaCPAN search engine.
  Searches for Perl modules on MetaCPAN.

  See: https://metacpan.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Package

  @api_url "https://fastapi.metacpan.org/v1/file/_search"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    from = (page - 1) * 20

    body = %{
      "query" => %{
        "multi_match" => %{
          "type" => "most_fields",
          "fields" => ["documentation", "documentation.*"],
          "analyzer" => "camelcase",
          "query" => query
        }
      },
      "filter" => %{
        "bool" => %{
          "must" => [
            %{"exists" => %{"field" => "documentation"}},
            %{"term" => %{"status" => "latest"}},
            %{"term" => %{"indexed" => 1}},
            %{"term" => %{"authorized" => 1}}
          ]
        }
      },
      "sort" => [
        %{"_score" => %{"order" => "desc"}},
        %{"date" => %{"order" => "desc"}}
      ],
      "_source" => ["documentation", "abstract"],
      "size" => 20,
      "from" => from
    }

    headers = [
      {"content-type", "application/json"},
      {"accept", "application/json"}
    ]

    case Req.post(@api_url, json: body, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"hits" => %{"hits" => hits}}) when is_list(hits) do
    Enum.map(hits, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(%{"_source" => source}) do
    module = source["documentation"]
    abstract = source["abstract"] || ""

    %Package{
      name: module,
      url: "https://metacpan.org/pod/#{module}",
      description: abstract,
      keywords: ["perl"]
    }
  end
end
