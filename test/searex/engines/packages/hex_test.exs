defmodule Searex.Engines.HexTest do
  use SearexCase, async: false

  alias Searex.Engines.Packages.Hex

  test "works" do
    # Use mock response data instead of VCR cassette (cassettes may contain compressed data)
    mock_body = [
      %{
        "name" => "ecto",
        "html_url" => "https://hex.pm/packages/ecto",
        "latest_version" => "3.12.5",
        "updated_at" => "2024-11-28T19:19:55.129439Z",
        "meta" => %{
          "description" => "A toolkit for data mapping and language integrated query for Elixir",
          "licenses" => ["Apache-2.0"],
          "maintainers" => [],
          "links" => %{
            "GitHub" => "https://github.com/elixir-ecto/ecto"
          }
        },
        "docs_html_url" => "https://hexdocs.pm/ecto/"
      }
    ]

    [result] = Hex.response(mock_body)

    assert result.name == "ecto"
    assert result.description == "A toolkit for data mapping and language integrated query for Elixir"
    assert result.version == "3.12.5"
  end
end
