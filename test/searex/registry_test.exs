defmodule Searex.RegistryTest do
  use SearexCase, async: false

  alias Searex.EngineRef
  alias Searex.Registry

  setup_all do
    Registry.init()
    :ok
  end

  describe "init/0" do
    test "loads dynamic engines" do
      {:ok, count} = Registry.init()
      assert count > 0
    end
  end

  describe "engines/1" do
    test "returns all engines as EngineRef structs" do
      engines = Registry.engines()
      assert is_list(engines)
      assert length(engines) > 100

      Enum.each(engines, fn engine ->
        assert %EngineRef{} = engine
        assert is_binary(engine.name)
        assert is_atom(engine.module)
        assert engine.source in [:static, :dynamic]
        assert is_list(engine.categories)
        assert is_list(engine.tags)
      end)
    end

    test "filters by categories" do
      engines = Registry.engines(categories: ["images"])
      assert length(engines) > 0

      Enum.each(engines, fn engine ->
        assert "images" in engine.categories
      end)
    end

    test "filters by tags" do
      engines = Registry.engines(tags: ["it"])
      assert length(engines) > 0

      Enum.each(engines, fn engine ->
        assert "it" in engine.tags
      end)
    end

    test "filters by source" do
      static = Registry.engines(source: :static)
      dynamic = Registry.engines(source: :dynamic)
      all = Registry.engines(source: :all)

      assert length(static) > 0
      assert length(dynamic) > 0
      assert length(all) == length(static) + length(dynamic)

      Enum.each(static, fn e -> assert e.source == :static end)
      Enum.each(dynamic, fn e -> assert e.source == :dynamic end)
    end

    test "filters disabled engines by default" do
      enabled = Registry.engines()
      all = Registry.engines(enabled_only: false)

      assert length(all) >= length(enabled)
    end
  end

  describe "get/1" do
    test "returns engine by name" do
      {:ok, engine} = Registry.get("git_hub")
      assert %EngineRef{} = engine
      assert engine.name == "git_hub"
      assert engine.source == :static
    end

    test "returns dynamic engine by name" do
      {:ok, engine} = Registry.get("fdroid")
      assert %EngineRef{} = engine
      assert engine.name == "fdroid"
      assert engine.source == :dynamic
    end

    test "returns error for unknown engine" do
      assert {:error, :not_found} = Registry.get("nonexistent_engine")
    end
  end

  describe "get!/1" do
    test "returns engine by name" do
      engine = Registry.get!("git_hub")
      assert %EngineRef{} = engine
      assert engine.name == "git_hub"
    end

    test "raises for unknown engine" do
      assert_raise RuntimeError, ~r/Engine not found/, fn ->
        Registry.get!("nonexistent_engine")
      end
    end
  end

  describe "engine_names/1" do
    test "returns sorted list of engine names" do
      names = Registry.engine_names()
      assert is_list(names)
      assert length(names) > 100
      assert names == Enum.sort(names)

      Enum.each(names, fn name ->
        assert is_binary(name)
      end)
    end

    test "filters by source" do
      static_names = Registry.engine_names(source: :static)
      dynamic_names = Registry.engine_names(source: :dynamic)
      all_names = Registry.engine_names(source: :all)

      assert length(static_names) > 0
      assert length(dynamic_names) > 0
      assert length(all_names) == length(static_names) + length(dynamic_names)
    end
  end

  describe "categories/0" do
    test "returns list of categories" do
      categories = Registry.categories()
      assert is_list(categories)
      assert length(categories) > 10
      assert "it" in categories
      assert "images" in categories
    end
  end

  describe "tags/0" do
    test "returns list of tags" do
      tags = Registry.tags()
      assert is_list(tags)
      assert length(tags) > 20
    end
  end

  describe "info/1" do
    test "returns engine info by name" do
      info = Registry.info("git_hub")
      assert is_map(info)
      assert info.name == "git_hub"
      assert info.source == :static
      assert is_list(info.categories)
      assert is_list(info.tags)
      assert is_map(info.about) or is_struct(info.about)
      assert is_map(info.config) or is_struct(info.config)
    end

    test "returns engine info by EngineRef" do
      {:ok, ref} = Registry.get("git_hub")
      info = Registry.info(ref)
      assert info.name == "git_hub"
    end

    test "returns nil for unknown engine" do
      assert Registry.info("nonexistent") == nil
    end
  end

  # Legacy API tests for backwards compatibility
  describe "legacy API" do
    test "all/0 returns static engine modules" do
      engines = Registry.all()
      assert is_list(engines)
      assert length(engines) > 100

      Enum.each(engines, fn engine ->
        assert is_atom(engine)
      end)
    end

    test "all/1 with include_dynamic: true returns all modules" do
      static = Registry.all()
      all = Registry.all(include_dynamic: true)
      assert length(all) > length(static)
    end

    test "by_category/1 returns modules" do
      engines = Registry.by_category("it")
      assert is_list(engines)
      assert length(engines) > 0

      Enum.each(engines, fn engine ->
        assert is_atom(engine)
      end)
    end
  end
end
