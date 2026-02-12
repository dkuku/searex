defmodule Searex.Engines.DeepLTest do
  use SearexCase, async: false

  alias Searex.Engines.DeepL
  alias Searex.Registry

  describe "metadata via Registry" do
    setup do
      Registry.init()
      :ok
    end

    test "engine info is available from YAML" do
      info = Registry.info("deep_l")
      assert info != nil
      assert info.name == "deep_l"
    end
  end

  describe "response/1" do
    test "parses translation response" do
      body = %{"translations" => [%{"text" => "Hello"}]}
      results = DeepL.response(body)
      assert length(results) == 1
    end

    test "handles empty response" do
      assert DeepL.response(%{}) == []
    end
  end
end
