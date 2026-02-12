defmodule Mix.Tasks.Engines.GenerateYaml do
  @moduledoc """
  Generates `priv/engines.yml` from existing static engine modules and settings.yml entries.

  This Mix task reads all static engine modules (those in @static_engines),
  extracts their metadata (tags, about, config), merges with settings.yml
  configuration (shortcuts, disabled status, extra params), and outputs
  a unified engines.yml file.

  ## Usage

      mix engines.generate_yaml

  ## Output

  Creates `priv/engines.yml` with all engines defined in the canonical schema.
  """

  use Mix.Task

  @shortdoc "Generate priv/engines.yml from existing engine modules and settings.yml"

  @settings_path "priv/settings.yml"
  @output_path "priv/engines.yml"

  # All static engine modules - mirrors the old @static_engines list
  @static_engines [
    Searex.Engines.Acfun,
    Searex.Engines.AdobeStock,
    Searex.Engines.Ads,
    Searex.Engines.Ahmia,
    Searex.Engines.Alpinelinux,
    Searex.Engines.AnnasArchive,
    Searex.Engines.Ansa,
    Searex.Engines.ApkMirror,
    Searex.Engines.AppleAppStore,
    Searex.Engines.AppleMaps,
    Searex.Engines.Archlinux,
    Searex.Engines.Arxiv,
    Searex.Engines.Artic,
    Searex.Engines.Ask,
    Searex.Engines.Baidu,
    Searex.Engines.Bandcamp,
    Searex.Engines.Bilibili,
    Searex.Engines.Bing,
    Searex.Engines.Brave,
    Searex.Engines.Bitbucket,
    Searex.Engines.Bitchute,
    Searex.Engines.Bpb,
    Searex.Engines.Bt4g,
    Searex.Engines.CccMedia,
    Searex.Engines.Chefkoch,
    Searex.Engines.Codeberg,
    Searex.Engines.Core,
    Searex.Engines.Cppreference,
    Searex.Engines.Crossref,
    Searex.Engines.CurrencyConvert,
    Searex.Engines.Dailymotion,
    Searex.Engines.Deezer,
    Searex.Engines.DeepL,
    Searex.Engines.Destatis,
    Searex.Engines.Deviantart,
    Searex.Engines.Dictzone,
    Searex.Engines.Digbt,
    Searex.Engines.Discourse,
    Searex.Engines.DockerHub,
    Searex.Engines.Dokuwiki,
    Searex.Engines.Duden,
    Searex.Engines.DuckDuckGo,
    Searex.Engines.Emojipedia,
    Searex.Engines.Etools,
    Searex.Engines.FDroid,
    Searex.Engines.FindThatMeme,
    Searex.Engines.Flickr,
    Searex.Engines.FlickrNoapi,
    Searex.Engines.Forgejo,
    Searex.Engines.Freesound,
    Searex.Engines.Frinkiac,
    Searex.Engines.Fyyd,
    Searex.Engines.Geizhals,
    Searex.Engines.Genius,
    Searex.Engines.Google,
    Searex.Engines.GooglePlay,
    Searex.Engines.GoogleScholar,
    Searex.Engines.Gitbook,
    Searex.Engines.Gitea,
    Searex.Engines.GitHub,
    Searex.Engines.GitHubCode,
    Searex.Engines.GitLab,
    Searex.Engines.Gogs,
    Searex.Engines.Goodreads,
    Searex.Engines.HackerNews,
    Searex.Engines.Huggingface,
    Searex.Engines.Jisho,
    Searex.Engines.Imdb,
    Searex.Engines.IlPost,
    Searex.Engines.Imgur,
    Searex.Engines.Ina,
    Searex.Engines.InternetArchive,
    Searex.Engines.Invidious,
    Searex.Engines.Ipernity,
    Searex.Engines.Iqiyi,
    Searex.Engines.LibRs,
    Searex.Engines.LibraryGenesis,
    Searex.Engines.Lastfm,
    Searex.Engines.Lemmy,
    Searex.Engines.Kickass,
    Searex.Engines.Libretranslate,
    Searex.Engines.Lingva,
    Searex.Engines.Livespace,
    Searex.Engines.Loc,
    Searex.Engines.Marginalia,
    Searex.Engines.Mastodon,
    Searex.Engines.MaterialIcons,
    Searex.Engines.Mediathekviewweb,
    Searex.Engines.Mdn,
    Searex.Engines.Metacpan,
    Searex.Engines.MicrosoftLearn,
    Searex.Engines.Mojeek,
    Searex.Engines.Mixcloud,
    Searex.Engines.Moviepilot,
    Searex.Engines.MullvadLeta,
    Searex.Engines.Mwmbl,
    Searex.Engines.Mymemory,
    Searex.Engines.Naver,
    Searex.Engines.Npms,
    Searex.Engines.Ninegag,
    Searex.Engines.Nyaa,
    Searex.Engines.Odysee,
    Searex.Engines.Onesearch,
    Searex.Engines.Ollama,
    Searex.Engines.Openclipart,
    Searex.Engines.Openaire,
    Searex.Engines.Openlibrary,
    Searex.Engines.Openrepos,
    Searex.Engines.Opensemantic,
    Searex.Engines.Openstreetmap,
    Searex.Engines.Openverse,
    Searex.Engines.Packages.Crates,
    Searex.Engines.Packages.Hex,
    Searex.Engines.Packages.Npm,
    Searex.Engines.Packages.RubyGems,
    Searex.Engines.Peertube,
    Searex.Engines.Photon,
    Searex.Engines.Pinterest,
    Searex.Engines.Piped,
    Searex.Engines.Piratebay,
    Searex.Engines.Pixabay,
    Searex.Engines.Podcastindex,
    Searex.Engines.Presearch,
    Searex.Engines.Pubmed,
    Searex.Engines.PyPI,
    Searex.Engines.Qwant,
    Searex.Engines.RadioBrowser,
    Searex.Engines.Recoll,
    Searex.Engines.Reddit,
    Searex.Engines.Repology,
    Searex.Engines.Reuters,
    Searex.Engines.Rottentomatoes,
    Searex.Engines.Rumble,
    Searex.Engines.SearchcodeCode,
    Searex.Engines.SearxEngine,
    Searex.Engines.SearxngJson,
    Searex.Engines.Selfhst,
    Searex.Engines.SemanticScholar,
    Searex.Engines.Sepiasearch,
    Searex.Engines.Seznam,
    Searex.Engines.Solidtorrents,
    Searex.Engines.Sourcehut,
    Searex.Engines.Soundcloud,
    Searex.Engines.Springer,
    Searex.Engines.Spotify,
    Searex.Engines.Startpage,
    Searex.Engines.StackExchange,
    Searex.Engines.Steam,
    Searex.Engines.Stract,
    Searex.Engines.Svgrepo,
    Searex.Engines.Tagesschau,
    Searex.Engines.Tineye,
    Searex.Engines.Tmdb,
    Searex.Engines.Tootfinder,
    Searex.Engines.Torznab,
    Searex.Engines.Twitter,
    Searex.Engines.Unsplash,
    Searex.Engines.Vimeo,
    Searex.Engines.Voidlinux,
    Searex.Engines.Wallhaven,
    Searex.Engines.Wikibooks,
    Searex.Engines.Wikicommons,
    Searex.Engines.Wikidata,
    Searex.Engines.Wikispecies,
    Searex.Engines.Wikipedia,
    Searex.Engines.Wolframalpha,
    Searex.Engines.Wordnik,
    Searex.Engines.X337,
    Searex.Engines.XpathEngine,
    Searex.Engines.Yacy,
    Searex.Engines.Yggtorrent,
    Searex.Engines.Yahoo,
    Searex.Engines.Yandex,
    Searex.Engines.YandexMusic,
    Searex.Engines.Yep,
    Searex.Engines.Youtube,
    Searex.Engines.Zlibrary
  ]

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("compile")

    Mix.shell().info("Generating engines.yml from #{length(@static_engines)} static modules...")

    # Load settings.yml for shortcut/disabled/extra config
    settings_engines = load_settings_engines()

    # Build engine entries from static modules
    static_entries =
      @static_engines
      |> Enum.map(fn module -> generate_entry_from_module(module, settings_engines) end)
      |> Enum.reject(&is_nil/1)

    # Build entries from settings.yml generic engines (xpath, json_engine, etc.)
    generic_entries =
      settings_engines
      |> Enum.filter(fn entry -> entry["engine"] in ["json_engine", "xpath", "html_engine", "xml_engine"] end)
      |> Enum.map(&generate_entry_from_generic/1)

    # Build entries for settings.yml engines that don't have a static module (variants, etc.)
    static_module_names = MapSet.new(static_entries, & &1["name"])
    generic_names = MapSet.new(generic_entries, & &1["name"])

    variant_entries =
      settings_engines
      |> Enum.reject(fn entry ->
        name = entry["name"]
        engine_type = entry["engine"]
        MapSet.member?(static_module_names, name) or
          MapSet.member?(generic_names, name) or
          engine_type in ["json_engine", "xpath", "html_engine", "xml_engine"]
      end)
      |> Enum.map(&generate_entry_from_settings_variant/1)
      |> Enum.reject(&is_nil/1)

    # Deduplicate: generic engines take precedence over static custom entries
    # Also remove static entries that are duplicated by variant entries
    generic_names = MapSet.new(generic_entries, & &1["name"])
    variant_names = MapSet.new(variant_entries, & &1["name"])

    deduped_static =
      Enum.reject(static_entries, fn entry ->
        MapSet.member?(generic_names, entry["name"]) or
          MapSet.member?(variant_names, entry["name"])
      end)

    all_entries = deduped_static ++ generic_entries ++ variant_entries

    # Write YAML
    yaml_content = generate_yaml(all_entries)
    File.write!(@output_path, yaml_content)

    Mix.shell().info("""
    Generated #{@output_path} with #{length(all_entries)} engines:
      - #{length(deduped_static)} custom engines (from static modules)
      - #{length(generic_entries)} generic engines (json/html/xml)
      - #{length(variant_entries)} variant engines (from settings.yml)
      - #{length(static_entries) - length(deduped_static)} duplicates removed
    """)
  end

  defp load_settings_engines do
    case YamlElixir.read_from_file(@settings_path) do
      {:ok, settings} -> Map.get(settings, "engines", [])
      {:error, _} -> []
    end
  end

  defp generate_entry_from_module(module, settings_engines) do
    if Code.ensure_loaded?(module) and function_exported?(module, :about, 0) do
      name = module_to_engine_name(module)
      about = module.about()
      config = module.config()
      tags = module.tags()

      # Find matching settings.yml entry
      settings = find_settings_entry(name, module, settings_engines)

      entry = %{
        "name" => name,
        "engine_type" => "custom",
        "module" => inspect(module),
        "shortcut" => get_shortcut(settings),
        "disabled" => get_disabled(settings, about),
        "timeout" => get_timeout(settings),
        "categories" => normalize_categories(config.categories),
        "tags" => normalize_tags(tags),
        "paging" => config.paging || false,
        "time_range_support" => config.time_range_support || false
      }

      entry =
        if config.results_per_page,
          do: Map.put(entry, "results_per_page", config.results_per_page),
          else: entry

      entry =
        if config.max_page,
          do: Map.put(entry, "max_page", config.max_page),
          else: entry

      # Add about section
      about_map = %{
        "website" => about.website,
        "wikidata_id" => about.wikidata_id,
        "official_api_documentation" => about.official_api_documentation,
        "use_official_api" => about.use_official_api,
        "require_api_key" => about.require_api_key,
        "results" => about.results
      }

      about_map = Map.reject(about_map, fn {_k, v} -> is_nil(v) end)

      entry =
        if map_size(about_map) > 0,
          do: Map.put(entry, "about", about_map),
          else: entry

      # Add extra params from settings
      entry = merge_extra_params(entry, settings)

      # Remove nil values
      Map.reject(entry, fn {_k, v} -> is_nil(v) end)
    end
  rescue
    _ -> nil
  end

  defp generate_entry_from_generic(settings_entry) do
    engine_type =
      case settings_entry["engine"] do
        "json_engine" -> "json_engine"
        "xpath" -> "html_engine"
        "html_engine" -> "html_engine"
        "xml_engine" -> "xml_engine"
      end

    entry = %{
      "name" => settings_entry["name"],
      "engine_type" => engine_type,
      "shortcut" => settings_entry["shortcut"],
      "disabled" => settings_entry["disabled"] || false,
      "timeout" => settings_entry["timeout"] || 3.0,
      "paging" => settings_entry["paging"] || false
    }

    # Copy all query/selector/xpath fields
    query_fields = [
      "search_url", "method", "request_body",
      "results_query", "url_query", "url_prefix", "title_query", "content_query",
      "thumbnail_query", "thumbnail_prefix", "suggestion_query",
      "author_query", "published_date_query",
      "results_selector", "url_selector", "title_selector", "content_selector",
      "thumbnail_selector", "suggestion_selector",
      "results_xpath", "url_xpath", "title_xpath", "content_xpath",
      "thumbnail_xpath", "suggestion_xpath", "published_xpath",
      "categories", "tags", "first_page_num", "page_size",
      "title_html_to_text", "content_html_to_text"
    ]

    entry =
      Enum.reduce(query_fields, entry, fn field, acc ->
        case settings_entry[field] do
          nil -> acc
          value -> Map.put(acc, field, value)
        end
      end)

    # Handle categories/tags
    entry =
      case entry["categories"] do
        nil -> Map.put(entry, "categories", [])
        cats when is_binary(cats) -> Map.put(entry, "categories", [cats])
        _ -> entry
      end

    entry =
      if entry["tags"] == nil,
        do: Map.put(entry, "tags", entry["categories"]),
        else: entry

    # Add about if present
    entry =
      if settings_entry["about"] do
        about_data =
          settings_entry["about"]
          |> Map.new(fn {k, v} -> {to_string(k), v} end)

        Map.put(entry, "about", about_data)
      else
        entry
      end

    Map.reject(entry, fn {_k, v} -> is_nil(v) end)
  end

  defp generate_entry_from_settings_variant(settings_entry) do
    name = settings_entry["name"]
    engine = settings_entry["engine"]

    # Try to find the module for this engine
    module = find_module_for_engine(engine)

    if module do
      entry = %{
        "name" => name,
        "engine_type" => "custom",
        "module" => inspect(module),
        "shortcut" => settings_entry["shortcut"],
        "disabled" => settings_entry["disabled"] || settings_entry["inactive"] || false,
        "timeout" => settings_entry["timeout"] || 3.0
      }

      # Copy categories
      entry =
        case settings_entry["categories"] do
          nil -> entry
          cats when is_binary(cats) -> Map.put(entry, "categories", [cats])
          cats when is_list(cats) -> Map.put(entry, "categories", cats)
          _ -> entry
        end

      entry = Map.put_new(entry, "categories", [])
      entry = Map.put(entry, "tags", entry["categories"])

      # Copy extra params that aren't standard fields
      standard_fields = ~w[name engine shortcut disabled inactive timeout categories tags about network]
      extra =
        settings_entry
        |> Map.drop(standard_fields)
        |> Map.reject(fn {_k, v} -> is_nil(v) end)

      entry =
        if map_size(extra) > 0,
          do: Map.put(entry, "extra", extra),
          else: entry

      Map.reject(entry, fn {_k, v} -> is_nil(v) end)
    end
  end

  defp find_module_for_engine(engine_name) when is_binary(engine_name) do
    # Map settings.yml engine names to module names
    module_name =
      engine_name
      |> String.replace(~r/[^a-zA-Z0-9]/, "_")
      |> Macro.camelize()

    module = Module.concat([Searex, Engines, module_name])

    if Code.ensure_loaded?(module) and function_exported?(module, :about, 0) do
      module
    else
      # Try packages namespace
      pkg_module = Module.concat([Searex, Engines, Packages, module_name])

      if Code.ensure_loaded?(pkg_module) and function_exported?(pkg_module, :about, 0) do
        pkg_module
      else
        nil
      end
    end
  end

  defp find_module_for_engine(_), do: nil

  defp module_to_engine_name(module) do
    module
    |> Module.split()
    |> List.last()
    |> Macro.underscore()
    |> String.replace("_", " ")
    |> String.trim()
    # Keep underscore format for engine name
    |> then(fn _name ->
      module
      |> Module.split()
      |> List.last()
      |> Macro.underscore()
    end)
  end

  defp find_settings_entry(name, module, settings_engines) do
    # Try to match by engine name (settings.yml uses different naming)
    module_base =
      module
      |> Module.split()
      |> List.last()
      |> Macro.underscore()

    Enum.find(settings_engines, fn entry ->
      entry_engine = entry["engine"]
      entry_name = entry["name"]

      # Match by engine field or by name
      entry_engine == module_base or
        entry_name == name or
        entry_name == String.replace(name, "_", " ") or
        normalize_engine_name(entry_engine) == normalize_engine_name(module_base)
    end)
  end

  defp normalize_engine_name(nil), do: nil

  defp normalize_engine_name(name) do
    name
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]/, "")
  end

  defp get_shortcut(nil), do: nil
  defp get_shortcut(settings), do: settings["shortcut"]

  defp get_disabled(nil, about), do: about.status != :working
  defp get_disabled(settings, about) do
    settings["disabled"] || settings["inactive"] || about.status != :working
  end

  defp get_timeout(nil), do: 3.0
  defp get_timeout(settings), do: settings["timeout"] || 3.0

  defp normalize_categories(nil), do: []
  defp normalize_categories(cats) when is_list(cats), do: cats
  defp normalize_categories(cat) when is_binary(cat), do: [cat]

  defp normalize_tags(nil), do: []
  defp normalize_tags(tags) when is_list(tags), do: tags
  defp normalize_tags(tag) when is_binary(tag), do: [tag]

  defp merge_extra_params(entry, nil), do: entry

  defp merge_extra_params(entry, settings) do
    standard_fields = ~w[name engine shortcut disabled inactive timeout categories tags about
                         paging time_range_support results_per_page max_page network]

    extra =
      settings
      |> Map.drop(standard_fields)
      |> Map.reject(fn {_k, v} -> is_nil(v) end)

    if map_size(extra) > 0 do
      Map.put(entry, "extra", extra)
    else
      entry
    end
  end

  defp generate_yaml(entries) do
    header = """
    # Searex Engine Registry
    # Generated by: mix engines.generate_yaml
    # This file defines ALL search engines available in Searex.
    #
    # Engine types:
    #   - custom: Elixir module with request/response logic (module field required)
    #   - json_engine: Generic JSON API engine (configured via YAML fields)
    #   - html_engine: Generic HTML scraping engine (CSS selectors)
    #   - xml_engine: Generic XML/Atom engine (XPath selectors)
    #
    # Schema per engine:
    #   name: unique identifier (required)
    #   engine_type: custom | json_engine | html_engine | xml_engine (required)
    #   module: Elixir module name (required for custom)
    #   shortcut: bang shortcut (optional)
    #   disabled: true/false (default: false)
    #   timeout: seconds (default: 3.0)
    #   categories: [list of categories]
    #   tags: [list of tags]
    #   paging: true/false (default: false)
    #   about: {website, wikidata_id, ...}
    #   # Generic engine fields: search_url, results_query, etc.

    """

    yaml_entries =
      entries
      |> Enum.sort_by(& &1["name"])
      |> Enum.map(&entry_to_yaml/1)
      |> Enum.join("\n")

    header <> yaml_entries
  end

  defp entry_to_yaml(entry) do
    lines = ["- name: #{yaml_value(entry["name"])}"]

    # Core fields in order
    lines = lines ++ field_line("engine_type", entry["engine_type"])
    lines = lines ++ field_line("module", entry["module"])
    lines = lines ++ field_line("shortcut", entry["shortcut"])

    lines =
      if entry["disabled"],
        do: lines ++ ["  disabled: true"],
        else: lines

    lines =
      if entry["timeout"] && entry["timeout"] != 3.0,
        do: lines ++ ["  timeout: #{entry["timeout"]}"],
        else: lines

    lines = lines ++ list_field_line("categories", entry["categories"])
    lines = lines ++ list_field_line("tags", entry["tags"])

    lines =
      if entry["paging"],
        do: lines ++ ["  paging: true"],
        else: lines

    lines =
      if entry["time_range_support"],
        do: lines ++ ["  time_range_support: true"],
        else: lines

    lines = lines ++ field_line("results_per_page", entry["results_per_page"])
    lines = lines ++ field_line("max_page", entry["max_page"])

    # About section
    lines =
      if entry["about"] do
        about = entry["about"]
        about_lines = ["  about:"]

        about_lines =
          Enum.reduce(
            ["website", "wikidata_id", "official_api_documentation",
             "use_official_api", "require_api_key", "results"],
            about_lines,
            fn key, acc ->
              case about[key] do
                nil -> acc
                false -> acc ++ ["    #{key}: false"]
                true -> acc ++ ["    #{key}: true"]
                val -> acc ++ ["    #{key}: #{yaml_value(val)}"]
              end
            end
          )

        if length(about_lines) > 1, do: lines ++ about_lines, else: lines
      else
        lines
      end

    # Generic engine fields
    generic_fields = [
      "search_url", "method", "request_body",
      "results_query", "url_query", "url_prefix", "url_template",
      "title_query", "content_query", "author_query",
      "published_date_query", "published_date_format",
      "metadata_template",
      "thumbnail_query", "thumbnail_prefix", "suggestion_query",
      "results_selector", "url_selector", "title_selector", "content_selector",
      "author_selector", "published_date_selector",
      "thumbnail_selector", "suggestion_selector",
      "results_xpath", "url_xpath", "title_xpath", "content_xpath",
      "author_xpath", "published_xpath",
      "thumbnail_xpath", "suggestion_xpath",
      "result_type", "img_src_query", "img_src_selector", "img_src_xpath",
      "width_query", "height_query",
      "first_page_num", "page_size",
      "title_html_to_text", "content_html_to_text"
    ]

    lines =
      Enum.reduce(generic_fields, lines, fn field, acc ->
        case entry[field] do
          nil -> acc
          false -> acc
          value -> acc ++ ["  #{field}: #{yaml_value(value)}"]
        end
      end)

    # Extra params (only simple scalar values - skip maps, complex structures)
    lines =
      if entry["extra"] && map_size(entry["extra"]) > 0 do
        extra_lines =
          entry["extra"]
          |> Enum.sort_by(fn {k, _v} -> k end)
          |> Enum.filter(fn {_k, v} -> is_simple_value?(v) end)
          |> Enum.map(fn {k, v} -> "    #{k}: #{yaml_value(v)}" end)

        if extra_lines != [] do
          lines ++ ["  extra:"] ++ extra_lines
        else
          lines
        end
      else
        lines
      end

    Enum.join(lines, "\n") <> "\n"
  end

  defp field_line(_key, nil), do: []
  defp field_line(key, value), do: ["  #{key}: #{yaml_value(value)}"]

  defp list_field_line(_key, nil), do: []
  defp list_field_line(_key, []), do: []

  defp list_field_line(key, items) when is_list(items) do
    items_str = items |> Enum.map(&yaml_value/1) |> Enum.join(", ")
    ["  #{key}: [#{items_str}]"]
  end

  defp yaml_value(value) when is_binary(value) do
    if String.contains?(value, [":", "#", "{", "}", "[", "]", ",", "&", "*", "?", "|",
                                 "-", "<", ">", "=", "!", "%", "@", "`", "\"", "'"]) or
       String.starts_with?(value, " ") or String.ends_with?(value, " ") do
      "\"#{String.replace(value, "\"", "\\\"")}\""
    else
      value
    end
  end

  defp yaml_value(value) when is_integer(value), do: "#{value}"
  defp yaml_value(value) when is_float(value), do: "#{value}"
  defp yaml_value(true), do: "true"
  defp yaml_value(false), do: "false"
  defp yaml_value(value) when is_atom(value), do: "#{value}"
  defp yaml_value(value) when is_map(value), do: inspect(value)
  defp yaml_value(value) when is_list(value), do: inspect(value)
  defp yaml_value(value), do: "\"#{value}\""

  defp is_simple_value?(v) when is_binary(v), do: true
  defp is_simple_value?(v) when is_integer(v), do: true
  defp is_simple_value?(v) when is_float(v), do: true
  defp is_simple_value?(v) when is_boolean(v), do: true
  defp is_simple_value?(v) when is_atom(v), do: true
  defp is_simple_value?(v) when is_list(v), do: Enum.all?(v, &is_simple_value?/1)
  defp is_simple_value?(_), do: false
end
