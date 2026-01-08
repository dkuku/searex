defmodule Searex.Helpers.JSONP do
  @moduledoc """
  Parser for JSONP responses.

  Extracts JSON data from JSONP callback wrappers like:
  - `callback([...])`
  - `window.something([...])`
  """

  @doc """
  Parses JSONP response and decodes JSON.

  ## Examples

      iex> parse("callback([1,2,3])")
      {:ok, [1, 2, 3]}

      iex> parse("window.foo([[\"test\", 123]])")
      {:ok, [["test", 123]]}

      iex> parse("invalid")
      {:error, :invalid_jsonp}
  """
  @spec decode(String.t()) :: {:ok, term()} | {:error, atom()}
  def decode(body) when is_binary(body) do
    with {:ok, json_str} <- extract_json(body) do
      Jason.decode(json_str)
    end
  end

  @doc """
  Extracts JSON string from JSONP wrapper.

  ## Examples

      iex> extract_json("callback([1,2,3])")
      {:ok, "[1,2,3]"}

      iex> extract_json("no parentheses")
      {:error, :invalid_jsonp}
  """
  @spec extract_json(String.t()) :: {:ok, String.t()} | {:error, :invalid_jsonp}
  def extract_json(body) when is_binary(body) do
    case Regex.run(~r/\((.*)\)/s, body, capture: :all_but_first) do
      [json_str] when byte_size(json_str) > 0 -> {:ok, json_str}
      _ -> {:error, :invalid_jsonp}
    end
  end
end
