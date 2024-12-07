defmodule Searex.TrackerUrlRemover do
  @regexes [
    ~r/utm_[^&]+/,
    ~r/(wkey|wemail)[^&]*/,
    ~r/(_hsenc|_hsmi|hsCtaTracking|__hssc|__hstc|__hsfp)[^&]*/,
    ~r/&$/
  ]

  def clean_url(url) when is_binary(url) do
    case URI.parse(url) do
      %URI{query: nil} -> url
      %URI{query: ""} -> url
      parsed_uri ->
        query = parsed_uri.query
        parsed_query = URI.decode_query(query)
        filtered_query = filter_query_params(parsed_query)

        if map_size(filtered_query) != map_size(parsed_query) do
          new_query = URI.encode_query(filtered_query)
          new_query = if new_query == "", do: nil, else: new_query
          %{parsed_uri | query: new_query}
          |> URI.to_string()
        else
          url
        end
    end
  end

  defp filter_query_params(query_params) do
    Enum.reject(query_params, fn {param_name, _value} ->
      Enum.any?(@regexes, fn regex ->
        Regex.match?(regex, param_name)
      end)
    end)
    |> Enum.into(%{})
  end
end

