defmodule Searex.Engines.MwmblTest do
  use SearexCase, async: false

  alias Searex.Engines.Mwmbl

  describe "tags/0" do
    test "returns expected tags" do
      assert Mwmbl.tags() == ~w[general web]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Mwmbl.about()

      assert about.website == "https://github.com/mwmbl/mwmbl"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == nil
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Mwmbl.config()

      assert config.paging == false
      assert config.time_range_support == false
      assert config.categories == ["general"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 1
    end
  end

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
