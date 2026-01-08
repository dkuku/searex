defmodule Searex.TrackerUrlRemover do
  @moduledoc false
  @regexes [
    ~r/utm_[^&]+/,
    ~r/(wkey|wemail)[^&]*/,
    ~r/(_hsenc|_hsmi|hsCtaTracking|__hssc|__hstc|__hsfp)[^&]*/,
    ~r/&$/
  ]

  def clean_url(url) when is_binary(url) do
    case URI.parse(url) do
      %URI{query: nil} ->
        url

      %URI{query: ""} ->
        url

      parsed_uri ->
        query = parsed_uri.query
        parsed_query = URI.decode_query(query)
        filtered_query = filter_query_params(parsed_query)

        if map_size(filtered_query) == map_size(parsed_query) do
          url
        else
          new_query = URI.encode_query(filtered_query)
          new_query = maybe_nilify_empty_query(new_query)
          URI.to_string(%{parsed_uri | query: new_query})
        end
    end
  end

  defp maybe_nilify_empty_query(""), do: nil
  defp maybe_nilify_empty_query(query), do: query

  defp filter_query_params(query_params) do
    query_params
    |> Enum.reject(fn {param_name, _value} ->
      Enum.any?(@regexes, fn regex ->
        Regex.match?(regex, param_name)
      end)
    end)
    |> Map.new()
  end
end
