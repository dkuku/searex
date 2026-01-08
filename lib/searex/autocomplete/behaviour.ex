defmodule Searex.Autocomplete.Behaviour do
  @moduledoc """
  Defines the common interface for autocomplete backends.
  """

  @callback suggest(query :: String.t(), locale :: String.t(), timeout :: non_neg_integer()) ::
              {:ok, list(String.t())} | {:error, any()}
end
