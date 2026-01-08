defmodule Searex.UserAgent do
  @moduledoc """
  User agent for Searex.
  """

  @doc """
  Returns a random user agent string.
  """
  @ua_list Jason.decode!(File.read!("priv/user_agents.json"))
  def random_user_agent do
    Enum.random(@ua_list)["ua"]
  end
end
