defmodule Searex.Engines.Dummy do
  @moduledoc """
  Dummy engine that returns empty results.
  Used for testing purposes.
  """
  @behaviour Searex.Engine.Custom

  @impl true
  def request(_query, _params) do
    # Return empty results - no HTTP request needed
    {:error, :not_implemented}
  end

  @impl true
  def response(_body) do
    []
  end
end
