defmodule Searex.Engines.NpmTest do
  use SearexCase, async: false

  alias Searex.Engines.Packages.Npm

  test "works" do
    # Use mock response data instead of VCR cassette (cassettes may contain compressed data)
    mock_body = %{
      "results" => [
        %{
          "package" => %{
            "name" => "ecto",
            "description" => "Modern Template Consolidation Engine",
            "links" => %{
              "bugs" => "https://github.com/jaredwray/ecto/issues",
              "homepage" => "https://github.com/jaredwray/ecto#readme",
              "npm" => "https://www.npmjs.com/package/ecto",
              "repository" => "https://github.com/jaredwray/ecto"
            },
            "maintainers" => [%{"username" => "jaredwray"}],
            "version" => "2.0.1",
            "date" => "2022-06-16T19:39:25.084Z"
          }
        }
      ]
    }

    [result] = Npm.response(mock_body)

    assert result.name == "ecto"
    assert result.description == "Modern Template Consolidation Engine"
    assert result.version == "2.0.1"
    assert result.repository == :npm
  end
end
