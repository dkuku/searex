defmodule Searex do
  @moduledoc """
  Documentation for `Searex`.
  """

  @doc """
  Evaluates numeric expressions.

  ## Examples

  iex> Searex.query("!eval 1 + 1")
  "2"
  iex> Searex.query("!clean_url http://example.com?utm_source=google&utm_medium=cpc&utm_campaign=test&utm_content=test&utm_term=test")
  {:ok, "http://example.com"}

  """

  def query(query) do
    case String.trim(query) do
      "!!" <> expression -> bang(expression)
      "!eval " <> expression -> eval(expression)
      "!clean_url " <> expression -> clean_url(expression)
      other -> other
    end
  end

  def bang(expression) do
    with [bang, query] <- String.split(expression, " ", parts: 2),
         search_query = %{external_bang: bang, query: query},
         search_url when is_binary(search_url) <- Searex.ExternalBangs.get_bang_url(search_query) do
      {:ok, search_url}
    else
      _ -> {:error, "No external bang found for #{expression}"}
    end
  end

  def eval(expression) do
    case Abacus.eval(expression) do
      {:ok, result} -> to_string(result)
      {:error, {_, _parser, error}} -> {:error, "parser error #{error}"}
      {:error, reason} -> {:error, "unsupported expression #{reason}"}
    end
  end

  def clean_url(url) do
    {:ok, Searex.TrackerUrlRemover.clean_url(url)}
  end
end
