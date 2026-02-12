defmodule Searex.Engines.RubyGemsTest do
  use SearexCase, async: false

  import AssertValue

  alias Searex.Engines.Packages.RubyGems

  @tag :integration
  test "works" do
    with_cassette "RubyGems_ecto" do
      {:ok, response} = RubyGems.request("ecto")
      results = RubyGems.response(response.body)

      assert is_list(results)

      if length(results) > 0 do
        result = List.first(results)
        assert %Searex.Results.Package{} = result
        assert is_binary(result.name)
        assert is_binary(result.url)
      end
    end
  end
end
