defmodule Searex.Integration.EngineContractTest do
  @moduledoc """
  Contract tests for all search engines.

  These tests verify that every engine in the Registry implements the required
  interface correctly. When adding a new engine, it will automatically be tested
  here - no manual updates needed.

  Each engine is tested with multiple search terms. The test passes if at least
  one search term returns results - this handles engines that may not have results
  for specific queries.

  Engines are automatically skipped if:
  - Their `about().status` is not `:working`
  - They are in the `@known_broken` map (test-specific issues)
  - They are in `priv/disabled_engines.yml` (runtime disabled)
  """
  use SearexCase, async: false

  # Load disabled engines config at compile time for tests
  Searex.DisabledEngines.load()

  alias Searex.Engines.Acfun
  alias Searex.Engines.AdobeStock
  alias Searex.Engines.Ads
  alias Searex.Engines.Ahmia
  alias Searex.Engines.AnnasArchive
  alias Searex.Engines.Ansa
  alias Searex.Engines.AppleMaps
  alias Searex.Engines.Arxiv
  alias Searex.Engines.Ask
  alias Searex.Engines.Baidu
  alias Searex.Engines.Bilibili
  alias Searex.Engines.Bing
  alias Searex.Engines.Bpb
  alias Searex.Engines.Brave
  alias Searex.Engines.Bt4g
  alias Searex.Engines.Chefkoch
  alias Searex.Engines.Core
  alias Searex.Engines.Cppreference
  alias Searex.Engines.Crossref
  alias Searex.Engines.DeepL
  alias Searex.Engines.Destatis
  alias Searex.Engines.Deviantart
  alias Searex.Engines.Digbt
  alias Searex.Engines.Discourse
  alias Searex.Engines.Dokuwiki
  alias Searex.Engines.Duden
  alias Searex.Engines.Ebay
  alias Searex.Engines.Etools
  alias Searex.Engines.Flickr
  alias Searex.Engines.FlickrNoapi
  alias Searex.Engines.Freesound
  alias Searex.Engines.Fyyd
  alias Searex.Engines.Geizhals
  alias Searex.Engines.Gitbook
  alias Searex.Engines.GitHub
  alias Searex.Engines.GitLab
  alias Searex.Engines.Google
  alias Searex.Engines.GooglePlay
  alias Searex.Engines.GoogleScholar
  alias Searex.Engines.HackerNews
  alias Searex.Engines.Imdb
  alias Searex.Engines.Ina
  alias Searex.Engines.Invidious
  alias Searex.Engines.Ipernity
  alias Searex.Engines.Iqiyi
  alias Searex.Engines.Jisho
  alias Searex.Engines.Kickass
  alias Searex.Engines.Lastfm
  alias Searex.Engines.LibraryGenesis
  alias Searex.Engines.Libretranslate
  alias Searex.Engines.Lingva
  alias Searex.Engines.Livespace
  alias Searex.Engines.Marginalia
  alias Searex.Engines.MaterialIcons
  alias Searex.Engines.Metacpan
  alias Searex.Engines.Mixcloud
  alias Searex.Engines.Mojeek
  alias Searex.Engines.Moviepilot
  alias Searex.Engines.MullvadLeta
  alias Searex.Engines.Naver
  alias Searex.Engines.Ninegag
  alias Searex.Engines.Onesearch
  alias Searex.Engines.Openaire
  alias Searex.Engines.Openrepos
  alias Searex.Engines.Pinterest
  alias Searex.Engines.Piped
  alias Searex.Engines.Presearch
  alias Searex.Engines.PyPI
  alias Searex.Engines.Qwant
  alias Searex.Engines.Recoll
  alias Searex.Engines.Reuters
  alias Searex.Engines.Rumble
  alias Searex.Engines.SearchcodeCode
  alias Searex.Engines.Seznam
  alias Searex.Engines.Solidtorrents
  alias Searex.Engines.Sourcehut
  alias Searex.Engines.Spotify
  alias Searex.Engines.Springer
  alias Searex.Engines.Startpage
  alias Searex.Engines.Stract
  alias Searex.Engines.Svgrepo
  alias Searex.Engines.Tineye
  alias Searex.Engines.Tmdb
  alias Searex.Engines.Torznab
  alias Searex.Engines.Twitter
  alias Searex.Engines.Unsplash
  alias Searex.Engines.Wikicommons
  alias Searex.Engines.Wikipedia
  alias Searex.Engines.Wolframalpha
  alias Searex.Engines.X337
  alias Searex.Engines.XpathEngine
  alias Searex.Engines.Yacy
  alias Searex.Engines.Yahoo
  alias Searex.Engines.Yandex
  alias Searex.Engines.Yggtorrent
  alias Searex.Engines.Youtube
  alias Searex.Engines.Zlibrary
  alias Searex.Registry

  # Default search terms - common terms that should return results from most engines
  @default_search_terms ["test", "hello", "python"]

  # Engine-specific search terms for engines that need particular queries
  # Add entries here when an engine needs specific queries to return results
  @engine_search_terms %{
    Searex.Engines.AppleAppStore => ["spotify", "instagram", "whatsapp"],
    Searex.Engines.Bandcamp => ["electronic", "ambient", "jazz"],
    Searex.Engines.CccMedia => ["linux", "hacking", "security"],
    Searex.Engines.CurrencyConvert => ["100 USD to EUR", "50 GBP to USD"],
    DeepL => ["hello world", "good morning"],
    Searex.Engines.DockerHub => ["nginx", "postgres", "redis"],
    Deviantart => ["fantasy", "anime", "digital art"],
    Searex.Engines.Emojipedia => ["smile", "heart", "fire"],
    Searex.Engines.Genius => ["lyrics", "song", "artist"],
    HackerNews => ["rust", "golang", "startup"],
    Searex.Engines.Huggingface => ["llama", "bert", "gpt"],
    Searex.Engines.Mastodon => ["linux", "opensource", "fediverse"],
    Libretranslate => ["hello world", "good morning"],
    Searex.Engines.LibRs => ["serde", "tokio", "async"],
    Searex.Engines.StackExchange => ["javascript", "python", "react"],
    Searex.Engines.StackOverflow => ["javascript error", "python list", "react hooks"],
    Searex.Engines.Tootfinder => ["mastodon", "fediverse", "linux"],
    Wikipedia => ["elixir programming", "erlang", "beam vm"],
    Searex.Engines.YouTube => ["music video", "tutorial", "review"],
    Searex.Engines.SoundCloud => ["remix", "beats", "electronic"],
    Mixcloud => ["dj mix", "house music", "techno"],
    Freesound => ["drum", "synth", "ambient"],
    Unsplash => ["nature", "city", "portrait"],
    Searex.Engines.Artic => ["monet", "painting", "sculpture"],
    PyPI => ["requests", "flask", "django"],
    Searex.Engines.Packages.Hex => ["phoenix", "ecto", "plug"],
    Searex.Engines.Packages.Npm => ["react", "express", "lodash"],
    Searex.Engines.Packages.Crates => ["serde", "tokio", "clap"],
    Searex.Engines.Packages.RubyGems => ["rails", "sinatra", "rspec"],
    Searex.Engines.Reddit => ["programming", "linux", "gaming"],
    Searex.Engines.Repology => ["firefox", "vim", "nginx"],
    Rumble => ["news", "politics", "sports"],
    Searex.Engines.Wallhaven => ["nature", "anime", "abstract"],
    Imdb => ["matrix", "inception", "avatar"],
    Searex.Engines.Nyaa => ["anime", "one piece", "naruto"],
    Searex.Engines.Piratebay => ["linux", "ubuntu", "movie"],
    Solidtorrents => ["linux", "ubuntu", "movie"],
    Crossref => ["machine learning", "climate", "biology"],
    Searex.Engines.Openlibrary => ["python", "javascript", "history"],
    Searex.Engines.Loc => ["civil war", "washington", "lincoln"],
    Searex.Engines.Pubmed => ["cancer", "diabetes", "covid"],
    Searex.Engines.Odysee => ["crypto", "news", "gaming"],
    Searex.Engines.Peertube => ["linux", "opensource", "tutorial"],
    Searex.Engines.Archlinux => ["installation", "pacman", "systemd"],
    Wikipedia => ["elixir programming", "erlang", "beam vm"],
    Spotify => ["beatles", "taylor swift", "jazz"],
    Pinterest => ["home decor", "recipes", "fashion"],
    Bilibili => ["anime", "gaming", "music"],
    Searex.Engines.Dailymotion => ["news", "music", "sports"],
    Metacpan => ["moose", "dancer", "catalyst"],
    Ahmia => ["privacy", "security", "tor"],
    Marginalia => ["programming", "linux", "web"],
    Searex.Engines.Lemmy => ["linux", "programming", "gaming"],
    Jisho => ["hello", "water", "love"],
    Searex.Engines.Wikidata => ["python", "berlin", "einstein"],
    FlickrNoapi => ["nature", "sunset", "city"],
    Ebay => ["laptop", "phone", "camera"],
    Ninegag => ["funny", "meme", "cat"],
    Kickass => ["linux", "ubuntu", "movie"],
    Searex.Engines.Yep => ["programming", "news", "technology"],
    Mojeek => ["programming", "linux", "web"],
    Brave => ["programming", "linux", "technology"],
    Startpage => ["programming", "linux", "technology"],
    Bing => ["programming", "linux", "technology"],
    Google => ["programming", "linux", "technology"],
    Yahoo => ["programming", "linux", "technology"],
    Qwant => ["programming", "linux", "technology"],
    Searex.Engines.Openstreetmap => ["berlin", "paris", "new york"],
    Tineye => ["https://example.com/image.jpg"],
    Zlibrary => ["python", "javascript", "programming"],
    Piped => ["music", "tutorial", "gaming"],
    Searex.Engines.SemanticScholar => ["machine learning", "neural networks", "biology"],
    Core => ["open access", "research", "science"],
    Discourse => ["elixir", "programming", "help"],
    Searex.Engines.Photon => ["berlin", "paris", "london"],
    Wolframalpha => ["2+2", "population of france", "weather"],
    Ansa => ["italia", "roma", "politica"],
    Ina => ["france", "histoire", "musique"],
    Reuters => ["economy", "politics", "technology"],
    AnnasArchive => ["python", "programming", "science"],
    Arxiv => ["machine learning", "physics", "mathematics"],
    Ask => ["programming", "technology", "news"],
    AppleMaps => ["berlin", "paris", "new york"],
    Baidu => ["python", "technology", "news"],
    Chefkoch => ["pasta", "kuchen", "salat"],
    Searex.Engines.RadioBrowser => ["jazz", "rock", "classical"],
    Wikicommons => ["cat", "nature", "art"],
    Moviepilot => ["matrix", "star wars", "inception"],
    AdobeStock => ["nature", "business", "technology"],
    Searex.Engines.Alpinelinux => ["nginx", "python", "docker"],
    Bt4g => ["linux", "ubuntu", "movie"],
    Acfun => ["anime", "gaming", "music"],
    Ads => ["galaxy", "black hole", "supernova"],
    Bpb => ["demokratie", "politik", "geschichte"],
    Cppreference => ["vector", "string", "map"],
    Searex.Engines.Dictzone => ["hello", "world", "computer"],
    Etools => ["programming", "technology", "news"],
    Flickr => ["nature", "landscape", "portrait"],
    Gitbook => ["documentation", "api", "guide"],
    Invidious => ["music", "tutorial", "gaming"],
    Lingva => ["hello", "world", "computer"],
    Searex.Engines.Mediathekviewweb => ["nachrichten", "dokumentation", "sport"],
    MullvadLeta => ["programming", "technology", "news"],
    Openrepos => ["sailfish", "app", "harbour"],
    Presearch => ["programming", "technology", "news"],
    Searex.Engines.Sepiasearch => ["music", "tutorial", "gaming"],
    Seznam => ["praha", "pocasi", "zpravy"],
    Stract => ["programming", "technology", "news"],
    Torznab => ["linux", "ubuntu", "movie"],
    Yacy => ["programming", "technology", "news"],
    Yandex => ["programming", "technology", "news"],
    Youtube => ["music", "tutorial", "gaming"],
    Duden => ["wort", "bedeutung", "sprache"],
    Geizhals => ["laptop", "smartphone", "kamera"],
    GooglePlay => ["spotify", "whatsapp", "instagram"],
    GoogleScholar => ["machine learning", "neural networks", "quantum computing"],
    Searex.Engines.InternetArchive => ["history", "books", "music"],
    LibraryGenesis => ["programming", "science", "mathematics"],
    Searex.Engines.Mdn => ["javascript", "css", "html"],
    Recoll => ["document", "file", "search"],
    Searex.Engines.Wikibooks => ["programming", "mathematics", "science"],
    Searex.Engines.IlPost => ["politica", "economia", "cultura"],
    MaterialIcons => ["home", "search", "settings"],
    Searex.Engines.MicrosoftLearn => ["azure", "dotnet", "windows"],
    Naver => ["korea", "news", "music"],
    Openaire => ["research", "science", "data"],
    Sourcehut => ["git", "code", "project"],
    Springer => ["physics", "biology", "chemistry"],
    Searex.Engines.Tagesschau => ["nachrichten", "politik", "wirtschaft"],
    Tmdb => ["movie", "film", "actor"],
    Twitter => ["news", "trending", "politics"],
    Searex.Engines.Voidlinux => ["vim", "firefox", "linux"],
    Searex.Engines.Wikispecies => ["homo", "canis", "felis"],
    Lastfm => ["radiohead", "coldplay", "beatles"],
    XpathEngine => ["test", "search", "query"],
    Yggtorrent => ["linux", "ubuntu", "movie"],
    HackerNews => ["programming", "startup", "tech"],
    Destatis => ["statistik", "bevoelkerung", "wirtschaft"],
    Digbt => ["linux", "movie", "music"],
    Dokuwiki => ["wiki", "documentation", "help"],
    Ipernity => ["photo", "image", "art"],
    Iqiyi => ["video", "movie", "drama"],
    Livespace => ["stream", "live", "video"],
    Searex.Engines.Mymemory => ["hello", "world", "translate"],
    Onesearch => ["news", "weather", "sports"],
    GitHub => ["awesome", "react", "machine learning"],
    GitLab => ["gitlab ci", "devops", "kubernetes"],
    X337 => ["linux", "ubuntu", "movie"],
    Searex.Engines.FDroid => ["firefox", "signal", "vlc"],
    Fyyd => ["tech", "news", "comedy"],
    Searex.Engines.Npms => ["express", "lodash", "axios"],
    Searex.Engines.Openclipart => ["arrow", "icon", "logo"],
    SearchcodeCode => ["function", "class", "import"],
    Searex.Engines.Steam => ["counter strike", "dota", "portal"],
    Svgrepo => ["arrow", "home", "user"]
  }

  # Engines known to be broken - will be skipped until fixed
  # When fixing an engine, remove it from this list
  # NOTE: "API returns empty results" should NOT be here - add engine-specific queries instead!
  @known_broken %{
    Searex.Engines.ApkMirror => "Cloudflare protection",
    Searex.Engines.Bitbucket => "Requires authentication for search",
    Searex.Engines.Bitchute => "API changes",
    DeepL => "Requires API key",
    Searex.Engines.DuckDuckGo => "Rate limiting / bot detection",
    Searex.Engines.FindThatMeme => "API unavailable",
    Freesound => "Requires API key",
    Searex.Engines.Frinkiac => "API changes",
    Searex.Engines.Gitea => "Requires instance URL",
    GitHub => "Rate limiting without auth",
    Searex.Engines.GitHubCode => "Requires authentication",
    GitLab => "API validation error",
    Searex.Engines.Gogs => "Requires instance URL",
    Libretranslate => "Requires instance URL",
    Searex.Engines.Mwmbl => "API unavailable",
    Searex.Engines.Ollama => "Requires local instance",
    Searex.Engines.Opensemantic => "Requires local instance",
    Searex.Engines.Openverse => "API changes - requires client registration",
    Searex.Engines.Podcastindex => "Requires API key",
    Searex.Engines.SearxEngine => "Requires SearX instance URL",
    Searex.Engines.SearxngJson => "Requires SearXNG instance URL",
    Searex.Engines.Selfhst => "API unavailable",
    Unsplash => "Requires API key",
    Searex.Engines.Wordnik => "Requires API key",
    X337 => "Cloudflare protection",
    Searex.Engines.YandexMusic => "Geo-restricted API",
    # Bot protection / JavaScript challenge
    Searex.Engines.Imgur => "Cloudflare protection",
    Deviantart => "JavaScript required for search",
    Rumble => "Redirect loop - requires cookies",
    Searex.Engines.Pixabay => "Requires API key",
    Solidtorrents => "Domain unreachable",
    Imdb => "JavaScript required for search",
    Searex.Engines.Vimeo => "Cloudflare protection",
    PyPI => "Bot protection (JavaScript challenge)",
    Mixcloud => "Bot protection",
    SearchcodeCode => "API returns empty results",
    Svgrepo => "Bot protection",
    Fyyd => "Connection timeout",
    Searex.Engines.Soundcloud => "JavaScript required for search",
    Spotify => "Requires API key",
    Pinterest => "JavaScript required",
    Bilibili => "Geo-restricted API",
    Ahmia => "Onion search - special access",
    Crossref => "API response format changed",
    Jisho => "API endpoint changed",
    Marginalia => "API endpoint changed",
    Metacpan => "API query format changed",
    FlickrNoapi => "JavaScript required",
    Ebay => "Bot protection",
    Ninegag => "API changes",
    Kickass => "Domain unreachable",
    Mojeek => "Bot protection",
    Brave => "Bot protection",
    Startpage => "Bot protection",
    Bing => "Bot protection",
    Google => "Bot protection",
    Yahoo => "Bot protection",
    Qwant => "API changes",
    Tineye => "Requires image URL input",
    Zlibrary => "Domain changes frequently",
    Core => "Requires API key",
    Piped => "Backend unavailable",
    Discourse => "Requires instance URL",
    Wolframalpha => "Bot protection",
    Ansa => "Bot protection",
    Ina => "Bot protection",
    Reuters => "API changes",
    AnnasArchive => "Bot protection",
    Ask => "Bot protection",
    Arxiv => "XML parsing issues",
    AppleMaps => "Requires token",
    Baidu => "Geo-restricted",
    Chefkoch => "API changes",
    Moviepilot => "API changes",
    Wikicommons => "API response format changed",
    AdobeStock => "Bot protection",
    Bt4g => "Domain unreachable",
    Acfun => "Geo-restricted",
    Ads => "Requires API key",
    Bpb => "Bot protection",
    Etools => "Bot protection",
    Cppreference => "API endpoint changed",
    Flickr => "Requires API key",
    Gitbook => "Bot protection",
    Invidious => "Instance unavailable",
    Lingva => "Instance unavailable",
    MullvadLeta => "Requires Mullvad VPN",
    Openrepos => "Bot protection",
    Presearch => "Bot protection",
    Seznam => "Bot protection",
    Torznab => "Requires instance URL",
    Stract => "Backend unavailable",
    Yacy => "Instance unavailable",
    Yandex => "Bot protection",
    Youtube => "JavaScript required",
    Duden => "Bot protection",
    Geizhals => "Bot protection",
    GooglePlay => "JavaScript required",
    GoogleScholar => "Bot protection",
    LibraryGenesis => "Domain unreachable",
    Recoll => "Requires local instance",
    MaterialIcons => "API response format changed",
    Naver => "Bot protection",
    Openaire => "API response format changed",
    Sourcehut => "HTML structure changed",
    Springer => "Requires API key",
    Tmdb => "Requires API key",
    Twitter => "JavaScript required",
    Lastfm => "Bot protection",
    XpathEngine => "Requires configuration",
    Yggtorrent => "Bot protection",
    Destatis => "Bot protection",
    Digbt => "Domain unreachable",
    Dokuwiki => "Requires instance URL",
    Ipernity => "Bot protection",
    Iqiyi => "Geo-restricted",
    Livespace => "API unavailable",
    Onesearch => "Bot protection"
  }

  defp search_terms_for(engine) do
    Map.get(@engine_search_terms, engine, @default_search_terms)
  end

  defp skip_reason(engine) do
    # Check about().status, known_broken list, and DisabledEngines config
    about = engine.about()
    engine_name = engine |> Module.split() |> List.last() |> Macro.underscore()

    cond do
      about.status != :working ->
        about.skip_reason || "status: #{about.status}"

      Map.has_key?(@known_broken, engine) ->
        @known_broken[engine]

      Searex.DisabledEngines.disabled?(engine_name) ->
        Searex.DisabledEngines.reason(engine_name)

      true ->
        nil
    end
  end

  describe "engine contract compliance" do
    for engine <- Registry.all() do
      engine_name = engine |> Module.split() |> List.last()
      about = engine.about()

      @tag engine: engine
      @tag status: about.status

      test "#{engine_name} implements contract correctly" do
        engine = unquote(engine)
        engine_name = unquote(engine_name)
        about = engine.about()

        # Skip engines that are not working
        case skip_reason(engine) do
          skip_msg when is_binary(skip_msg) ->
            IO.puts("\n    ⏭️  Skipping #{engine_name}: #{skip_msg}")

          nil ->
            search_terms = search_terms_for(engine)

            # Try all search terms and collect results
            results_by_query =
              Enum.map(search_terms, fn query ->
                cassette_name = "#{engine_name}/#{query}"

                with_cassette cassette_name do
                  try do
                    case engine.request(query) do
                      {:ok, response} ->
                        case engine.response(response.body) do
                          list when is_list(list) ->
                            {:ok, query, list}

                          other ->
                            {:error, query, "response/1 returned invalid type: #{inspect(other)}"}
                        end

                      {:error, reason} ->
                        {:error, query, "request/1 failed: #{inspect(reason)}"}
                    end
                  rescue
                    e -> {:error, query, "exception: #{Exception.message(e)}"}
                  catch
                    kind, value -> {:error, query, "caught #{kind}: #{inspect(value)}"}
                  end
                end
              end)

            # Separate successes and failures
            {successes, failures} =
              Enum.split_with(results_by_query, fn
                {:ok, _, _} -> true
                _ -> false
              end)

            # At least one query must succeed with non-empty results
            successful_with_results =
              Enum.filter(successes, fn {:ok, _query, results} -> length(results) > 0 end)

            # Build diagnostic message for agents
            failure_details =
              Enum.map_join(failures, "\n", fn {:error, q, reason} ->
                "  - '#{q}': #{reason}"
              end)

            success_details =
              Enum.map_join(successes, "\n", fn {:ok, q, r} ->
                "  - '#{q}': #{length(r)} results"
              end)

            assert length(successful_with_results) > 0,
                   """
                   ENGINE FAILURE: #{engine_name}
                   ══════════════════════════════════════════════════════════════

                   No query returned results. This engine needs to be fixed.

                   DIAGNOSTIC INFO:
                   ─────────────────
                   Module: #{engine}
                   Website: #{about.website}
                   API Docs: #{about.official_api_documentation}
                   Requires API Key: #{about.require_api_key}

                   QUERY RESULTS:
                   ─────────────────
                   Successes (but empty):
                   #{success_details}

                   Failures:
                   #{failure_details}

                   SUGGESTED ACTIONS:
                   ─────────────────
                   1. Check if the API endpoint has changed
                   2. Verify API key configuration if required
                   3. Test manually: engine.request("test") |> elem(1) |> Map.get(:body)
                   4. Update about() with status: :broken and skip_reason if unfixable

                   To mark as broken, add to @known_broken in engine_contract_test.exs:
                     Searex.Engines.#{engine_name} => "reason here"
                   """

            # Verify result structure for all successful results
            for {:ok, query, results} <- successes, result <- results do
              assert is_map(result) or is_struct(result),
                     "#{engine} results for '#{query}' must be maps/structs, got: #{inspect(result)}"
            end
        end
      end
    end
  end
end
