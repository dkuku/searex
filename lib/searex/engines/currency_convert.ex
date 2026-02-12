defmodule Searex.Engines.CurrencyConvert do
  @moduledoc """
  Currency conversion using DuckDuckGo's currency API.
  Converts between different currencies.

  See: https://duckduckgo.com/api
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://duckduckgo.com/js/spice/currency/1"

  @impl true
  def request(_query, params \\ %{}) do
    from = params["from"] || "USD"
    to = params["to"] || "EUR"

    search_url = "#{@base_url}/#{from}/#{to}"

    case Req.get(search_url) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body, _params \\ %{}) do
    case Searex.Helpers.JSONP.decode(body) do
      {:ok,
       %{
         "amount" => amount,
         "from" => from,
         "to" => [%{"mid" => rate, "quotecurrency" => to}],
         "timestamp" => timestamp
       }}
      when is_number(rate) ->
        converted = amount * rate
        answer = "#{amount} #{from} = #{:erlang.float_to_binary(converted, decimals: 2)} #{to}"

        [
          %SearchResult{
            title: "Currency Conversion",
            url: "https://duckduckgo.com/?q=#{from}+to+#{to}",
            content: answer,
            published_date: timestamp,
            answer: answer,
            engine: "currency_convert"
          }
        ]

      _ ->
        []
    end
  end
end
