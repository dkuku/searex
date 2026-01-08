defmodule Searex.Engines.CargoTest do
  use SearexCase, async: false

  alias Searex.Engines.Packages.Crates

  test "works" do
    # Use mock response data instead of VCR cassette (cassettes may contain compressed data)
    mock_body = %{
      "crates" => [
        %{
          "name" => "actix",
          "homepage" => "https://actix.rs/",
          "description" => "Actor framework for Rust",
          "max_version" => "0.13.5",
          "updated_at" => "2024-06-09T18:41:11.428390+00:00",
          "keywords" => nil,
          "repository" => "https://github.com/actix/actix",
          "documentation" => "https://docs.rs/actix/"
        }
      ]
    }

    [result] = Crates.response(mock_body)

    assert result.name == "actix"
    assert result.description == "Actor framework for Rust"
    assert result.version == "0.13.5"
    assert result.repository == :crates
  end
end
