defmodule Searex.Integration.GenericEngineLoaderTest do
  @moduledoc """
  Integration tests for the generic engine loader.

  Tests loading engines from YAML configuration and dynamic module creation.
  """
  use SearexCase, async: false

  alias Searex.Engines.Generic.EngineLoader
  alias Searex.Engines.Generic.JsonEngine

  describe "load_engines/0" do
    test "loads generic engines from settings.yml" do
      engines = EngineLoader.load_engines()

      assert is_map(engines)
      assert map_size(engines) > 0

      assert Map.has_key?(engines, "mdn")
      assert Map.has_key?(engines, "packagist")
    end

    test "each engine has required fields" do
      engines = EngineLoader.load_engines()

      for {name, engine} <- engines do
        assert engine.name == name
        assert engine.type in [:json, :html, :xml]
        assert engine.module in [JsonEngine, Searex.Engines.Generic.HtmlEngine, Searex.Engines.Generic.XmlEngine]
        assert is_map(engine.config)
      end
    end
  end

  describe "get_engine/1" do
    test "returns engine when found" do
      assert {:ok, engine} = EngineLoader.get_engine("mdn")
      assert engine.name == "mdn"
      assert engine.type == :json
    end

    test "returns error when not found" do
      assert {:error, :not_found} = EngineLoader.get_engine("nonexistent_engine")
    end
  end

  describe "list_engine_names/0" do
    test "returns sorted list of engine names" do
      names = EngineLoader.list_engine_names()

      assert is_list(names)
      assert length(names) > 0
      assert names == Enum.sort(names)
      assert "mdn" in names
    end
  end

  describe "search/3" do
    test "performs search using json engine" do
      cassette_name = "engine_loader/mdn_search"

      with_cassette cassette_name do
        assert {:ok, results} = EngineLoader.search("mdn", "javascript")
        assert is_list(results)
        assert length(results) > 0

        first = List.first(results)
        assert is_struct(first, Searex.Results.SearchResult)
        assert is_binary(first.url)
        assert is_binary(first.title)
      end
    end

    test "returns error for unknown engine" do
      assert {:error, :not_found} = EngineLoader.search("unknown", "test")
    end
  end

  describe "create_engine_module/1" do
    test "creates a dynamic module for an engine" do
      {:ok, engine} = EngineLoader.get_engine("mdn")
      assert {:ok, module} = EngineLoader.create_engine_module(engine)

      assert is_atom(module)
      assert function_exported?(module, :tags, 0)
      assert function_exported?(module, :about, 0)
      assert function_exported?(module, :config, 0)
      assert function_exported?(module, :request, 1)
      assert function_exported?(module, :request, 2)
      assert function_exported?(module, :response, 1)
    end

    test "dynamic module implements Searex.Engine behaviour" do
      {:ok, engine} = EngineLoader.get_engine("packagist")
      {:ok, module} = EngineLoader.create_engine_module(engine)

      tags = module.tags()
      assert is_list(tags)

      about = module.about()
      assert is_struct(about, Searex.About)

      config = module.config()
      assert is_struct(config, Searex.Config)
    end
  end

  describe "create_all_engine_modules/0" do
    test "creates modules for all generic engines" do
      results = EngineLoader.create_all_engine_modules()

      assert is_list(results)
      assert length(results) > 0

      for result <- results do
        assert match?({:ok, _module}, result)
      end
    end
  end
end
