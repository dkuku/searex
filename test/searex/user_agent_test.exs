defmodule Searex.UserAgentTest do
  use SearexCase, async: false

  alias Searex.UserAgent

  test "random_user_agent/0 returns a random user agent string" do
    assert is_binary(UserAgent.random_user_agent())

    assert 1..10
           |> Enum.map(fn _ -> UserAgent.random_user_agent() end)
           |> Enum.uniq()
           |> Enum.count()
           |> Kernel.>=(5)
  end
end
