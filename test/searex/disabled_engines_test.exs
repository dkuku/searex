defmodule Searex.DisabledEnginesTest do
  use ExUnit.Case, async: false

  alias Searex.DisabledEngines

  setup do
    # Reset state before each test
    :persistent_term.put(:searex_disabled_engines, [])
    :ok
  end

  describe "load/0" do
    test "loads disabled engines from config file" do
      {:ok, count} = DisabledEngines.load()
      assert count > 0
    end
  end

  describe "disabled?/1" do
    test "returns true for disabled engine" do
      DisabledEngines.load()
      assert DisabledEngines.disabled?("spotify")
    end

    test "returns false for enabled engine" do
      DisabledEngines.load()
      refute DisabledEngines.disabled?("hacker_news")
    end
  end

  describe "reason/1" do
    test "returns reason for disabled engine" do
      DisabledEngines.load()
      assert DisabledEngines.reason("spotify") == "requires_api_key"
    end

    test "returns nil for enabled engine" do
      DisabledEngines.load()
      assert DisabledEngines.reason("hacker_news") == nil
    end
  end

  describe "all/0" do
    test "returns list of disabled engines" do
      DisabledEngines.load()
      all = DisabledEngines.all()
      assert is_list(all)
      assert length(all) > 0

      Enum.each(all, fn entry ->
        assert is_map(entry)
        assert Map.has_key?(entry, :name)
        assert Map.has_key?(entry, :reason)
      end)
    end
  end

  describe "names/0" do
    test "returns list of disabled engine names" do
      DisabledEngines.load()
      names = DisabledEngines.names()
      assert is_list(names)
      assert "spotify" in names
    end
  end

  describe "enable/1" do
    test "removes engine from disabled list" do
      DisabledEngines.load()
      assert DisabledEngines.disabled?("spotify")

      DisabledEngines.enable("spotify")
      refute DisabledEngines.disabled?("spotify")
    end
  end

  describe "disable/2" do
    test "adds engine to disabled list" do
      DisabledEngines.load()
      refute DisabledEngines.disabled?("hacker_news")

      DisabledEngines.disable("hacker_news", "test_reason")
      assert DisabledEngines.disabled?("hacker_news")
      assert DisabledEngines.reason("hacker_news") == "test_reason"
    end

    test "does not duplicate if already disabled" do
      DisabledEngines.load()
      initial_count = length(DisabledEngines.all())

      DisabledEngines.disable("spotify", "another_reason")
      assert length(DisabledEngines.all()) == initial_count
    end
  end
end
