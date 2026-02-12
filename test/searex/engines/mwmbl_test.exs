defmodule Searex.Engines.MwmblTest do
  use SearexCase, async: false

  alias Searex.Engines.Mwmbl

  describe "request/2" do
    test "fetches search results successfully" do
      with_cassette "mwmbl_elixir" do
        {:ok, response} = Mwmbl.request("elixir")

        assert response.status == 200
        assert is_list(response.body)
        assert response.request_url =~ "api.mwmbl.org"
      end
    end
  end

  describe "response/1" do
    test "parses search results correctly" do
      with_cassette "mwmbl_elixir" do
        results =
          "elixir"
          |> Mwmbl.request()
          |> then(fn {:ok, response} -> response.body end)
          |> Mwmbl.response()

        assert is_list(results)

        # Check if we got results
        if results != [] do
          first_result = List.first(results)
          assert first_result.url
          assert first_result.title
          assert first_result.engine == "mwmbl"
        end
      end
    end
  end
end
