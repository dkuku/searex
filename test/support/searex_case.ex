defmodule SearexCase do
  @moduledoc false
  use ExUnit.CaseTemplate

  using do
    quote do
      use Mimic

      import Searex.Cassette

      require Searex.Cassette
    end
  end
end
