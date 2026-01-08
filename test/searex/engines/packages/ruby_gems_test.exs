defmodule Searex.Engines.RubyGemsTest do
  use SearexCase, async: false

  import AssertValue

  alias Searex.Engines.Packages.RubyGems

  test "works" do
    with_cassette "RubyGems_ecto" do
      data =
        "ecto"
        |> RubyGems.request()
        |> then(fn {:ok, response} -> response.body end)
        |> RubyGems.response()
        |> Enum.find(&(&1.name == "ector-multi"))

      assert_value(
        data == %Searex.Results.Package{
          name: "ector-multi",
          description: "Grouping multiple DB operations in a single transaction. 100% Inspired by Ecto",
          links: [
            {"project_uri", "https://rubygems.org/gems/ector-multi"},
            {"homepage_uri", "http://github.com/emancu/ector-multi"},
            {"gem_uri", "https://rubygems.org/gems/ector-multi-0.0.2.gem"},
            {"documentation_uri", "https://www.rubydoc.info/gems/ector-multi/0.0.2"}
          ],
          url: "http://github.com/emancu/ector-multi",
          licenses: ["MIT"],
          maintainers: ["Emiliano Mancuso"],
          version: "0.0.2",
          published_date: nil,
          keywords: nil,
          repository: :ruby_gems
        }
      )
    end
  end
end
