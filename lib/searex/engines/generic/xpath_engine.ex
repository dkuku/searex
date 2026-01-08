defmodule Searex.Engines.Generic.XpathEngine do
  @moduledoc """
  A generic XPath/HTML engine that can be configured via YAML settings.

  This engine allows defining search engines that return HTML responses
  and use XPath selectors to extract results, without writing custom code.

  ## Configuration Options

  ### Request
  - `search_url` - URL template with placeholders: `{query}`, `{pageno}`, `{lang}`, `{time_range}`, `{safe_search}`
  - `method` - HTTP method (default: "GET")
  - `request_body` - Body template for POST requests
  - `headers` - Additional HTTP headers
  - `cookies` - Cookies to send with request

  ### Paging
  - `paging` - Whether engine supports paging (default: false)
  - `page_size` - Results per page (default: 1)
  - `first_page_num` - First page number (default: 1)

  ### XPath Selectors
  - `results_xpath` - XPath to select result containers (optional, for grouped results)
  - `url_xpath` - XPath to extract result URL
  - `title_xpath` - XPath to extract result title
  - `content_xpath` - XPath to extract result content/description
  - `thumbnail_xpath` - XPath to extract thumbnail URL
  - `suggestion_xpath` - XPath to extract search suggestions
  - `cached_xpath` - XPath to extract cached URL
  - `cached_url` - Prefix for cached URLs

  ## Example YAML Configuration

      - name: bitbucket
        engine: xpath
        paging: true
        search_url: https://bitbucket.org/repo/all/{pageno}?name={query}
        url_xpath: //article[@class="repo-summary"]//a[@class="repo-link"]/@href
        title_xpath: //article[@class="repo-summary"]//a[@class="repo-link"]
        content_xpath: //article[@class="repo-summary"]/p
  """

  alias Searex.Results.SearchResult

  @type config :: %{
          name: String.t(),
          search_url: String.t(),
          method: String.t(),
          request_body: String.t() | nil,
          headers: map(),
          cookies: map(),
          paging: boolean(),
          page_size: integer(),
          first_page_num: integer(),
          results_xpath: String.t() | nil,
          url_xpath: String.t() | nil,
          title_xpath: String.t() | nil,
          content_xpath: String.t() | nil,
          thumbnail_xpath: String.t() | nil,
          suggestion_xpath: String.t() | nil,
          cached_xpath: String.t() | nil,
          cached_url: String.t(),
          categories: list(String.t()),
          shortcut: String.t() | nil,
          timeout: float(),
          lang_all: String.t()
        }

  @default_config %{
    method: "GET",
    request_body: nil,
    headers: %{},
    cookies: %{},
    paging: false,
    page_size: 1,
    first_page_num: 1,
    results_xpath: nil,
    url_xpath: nil,
    title_xpath: nil,
    content_xpath: nil,
    thumbnail_xpath: nil,
    suggestion_xpath: nil,
    cached_xpath: nil,
    cached_url: "",
    categories: [],
    shortcut: nil,
    timeout: 3.0,
    lang_all: "en"
  }

  @doc """
  Creates a new XPath engine configuration from a map.
  """
  @spec new(map()) :: config()
  def new(opts) when is_map(opts) do
    Map.merge(@default_config, normalize_config(opts))
  end

  @doc """
  Builds the request for the XPath engine.
  """
  @spec request(config(), String.t(), map()) :: {:ok, map()} | {:error, any()}
  def request(config, query, params \\ %{}) do
    url = build_url(config, query, params)
    headers = build_headers(config)

    case config.method do
      "POST" ->
        body = build_body(config, query, params)
        do_post_request(url, body, headers)

      _ ->
        do_get_request(url, headers)
    end
  end

  @doc """
  Parses the HTML response and extracts results using XPath selectors.
  """
  @spec response(config(), String.t()) :: list(SearchResult.t())
  def response(config, body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        results = extract_results(config, document)
        suggestions = extract_suggestions(config, document)
        results ++ suggestions

      {:error, _reason} ->
        []
    end
  end

  def response(_config, _body), do: []

  defp normalize_config(opts) do
    Map.new(opts, fn {k, v} -> {normalize_key(k), v} end)
  end

  defp normalize_key(key) when is_binary(key), do: String.to_atom(key)
  defp normalize_key(key) when is_atom(key), do: key

  defp build_url(config, query, params) do
    pageno = calculate_pageno(config, params)
    lang = params["language"] || config.lang_all

    config.search_url
    |> String.replace("{query}", URI.encode_www_form(query))
    |> String.replace("{pageno}", to_string(pageno))
    |> String.replace("{lang}", lang)
    |> String.replace("{time_range}", build_time_range(config, params))
    |> String.replace("{safe_search}", build_safe_search(config, params))
  end

  defp calculate_pageno(config, params) do
    page = params["pageno"] || 1
    (page - 1) * config.page_size + config.first_page_num
  end

  defp build_time_range(_config, _params), do: ""
  defp build_safe_search(_config, _params), do: ""

  defp build_headers(config) do
    base_headers = [
      {"accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"},
      {"user-agent", Searex.UserAgent.random_user_agent()}
    ]

    custom_headers =
      Enum.map(config.headers, fn {k, v} -> {to_string(k), to_string(v)} end)

    base_headers ++ custom_headers
  end

  defp build_body(config, query, params) do
    case config.request_body do
      nil ->
        ""

      body_template ->
        pageno = calculate_pageno(config, params)
        lang = params["language"] || config.lang_all

        body_template
        |> String.replace("{query}", query)
        |> String.replace("{pageno}", to_string(pageno))
        |> String.replace("{lang}", lang)
    end
  end

  defp do_get_request(url, headers) do
    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} -> {:ok, %{body: body, status: 200, request_url: url}}
      {:ok, %{status: status}} -> {:error, {:http_error, status}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp do_post_request(url, body, headers) do
    case Req.post(url, body: body, headers: headers) do
      {:ok, %{status: 200, body: body}} -> {:ok, %{body: body, status: 200, request_url: url}}
      {:ok, %{status: status}} -> {:error, {:http_error, status}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp extract_results(config, document) do
    case config.results_xpath do
      nil ->
        extract_flat_results(config, document)

      "" ->
        extract_flat_results(config, document)

      results_xpath ->
        extract_grouped_results(config, document, results_xpath)
    end
  end

  defp extract_grouped_results(config, document, results_xpath) do
    document
    |> xpath_select(results_xpath)
    |> Enum.map(&extract_result_from_container(config, &1))
    |> Enum.reject(&is_nil/1)
  end

  defp extract_flat_results(config, document) do
    urls = document |> xpath_select(config.url_xpath) |> extract_urls(config)
    titles = document |> xpath_select(config.title_xpath) |> Enum.map(&extract_text/1)
    contents = document |> xpath_select(config.content_xpath) |> Enum.map(&extract_text/1)

    urls
    |> Enum.zip(titles)
    |> Enum.zip(pad_list(contents, length(urls), ""))
    |> Enum.map(fn {{url, title}, content} ->
      %SearchResult{
        url: url,
        title: title,
        content: content,
        engine: config[:name] || "xpath_engine"
      }
    end)
  end

  defp extract_result_from_container(config, container) do
    url = extract_url_from_element(config, container)
    title = extract_text_from_xpath(container, config.title_xpath)

    if url && title do
      content = extract_text_from_xpath(container, config.content_xpath) || ""
      thumbnail = extract_url_from_xpath(config, container, config.thumbnail_xpath)

      result = %SearchResult{
        url: url,
        title: title,
        content: content,
        engine: config[:name] || "xpath_engine"
      }

      if thumbnail do
        %{result | thumbnail: thumbnail}
      else
        result
      end
    end
  end

  defp extract_url_from_element(config, container) do
    case config.url_xpath do
      nil ->
        nil

      "" ->
        nil

      xpath ->
        extract_value_from_xpath(container, xpath, config)
    end
  end

  defp extract_url_from_xpath(_config, _container, nil), do: nil
  defp extract_url_from_xpath(_config, _container, ""), do: nil

  defp extract_url_from_xpath(config, container, xpath) do
    extract_value_from_xpath(container, xpath, config)
  end

  defp extract_text_from_xpath(_container, nil), do: nil
  defp extract_text_from_xpath(_container, ""), do: nil

  defp extract_text_from_xpath(container, xpath) do
    {selector, attr} = parse_xpath_with_attr(xpath)

    case attr do
      nil ->
        container
        |> xpath_select(selector)
        |> Enum.map(&extract_text/1)
        |> List.first()

      attr_name ->
        container
        |> xpath_select(selector)
        |> Enum.flat_map(&Floki.attribute(&1, attr_name))
        |> List.first()
    end
  end

  defp extract_value_from_xpath(container, xpath, config) do
    {selector, attr} = parse_xpath_with_attr(xpath)

    case attr do
      nil ->
        container
        |> xpath_select(selector)
        |> extract_urls(config)
        |> List.first()

      attr_name ->
        url =
          container
          |> xpath_select(selector)
          |> Enum.flat_map(&Floki.attribute(&1, attr_name))
          |> List.first()

        if url, do: resolve_url(url, config.search_url)
    end
  end

  defp parse_xpath_with_attr(xpath) do
    cond do
      String.ends_with?(xpath, "/@href") ->
        {String.replace_suffix(xpath, "/@href", ""), "href"}

      String.ends_with?(xpath, "/@src") ->
        {String.replace_suffix(xpath, "/@src", ""), "src"}

      String.match?(xpath, ~r/\/@([a-zA-Z_-]+)$/) ->
        [_, attr] = Regex.run(~r/\/@([a-zA-Z_-]+)$/, xpath)
        {Regex.replace(~r/\/@[a-zA-Z_-]+$/, xpath, ""), attr}

      xpath == "./@href" or xpath == "@href" ->
        {".", "href"}

      xpath == "./@src" or xpath == "@src" ->
        {".", "src"}

      String.match?(xpath, ~r/^\.?\/@([a-zA-Z_-]+)$/) ->
        [_, attr] = Regex.run(~r/^\.?\/@([a-zA-Z_-]+)$/, xpath)
        {".", attr}

      true ->
        {xpath, nil}
    end
  end

  defp extract_suggestions(config, document) do
    case config.suggestion_xpath do
      nil ->
        []

      "" ->
        []

      xpath ->
        document
        |> xpath_select(xpath)
        |> Enum.map(&extract_text/1)
        |> Enum.map(fn suggestion ->
          %SearchResult{
            suggestion: suggestion,
            engine: config[:name] || "xpath_engine"
          }
        end)
    end
  end

  defp extract_urls(elements, config) do
    elements
    |> Enum.map(&extract_url(&1, config))
    |> Enum.reject(&is_nil/1)
  end

  defp extract_url(element, config) do
    url =
      case element do
        {_tag, attrs, _children} ->
          Enum.find_value(attrs, fn
            {"href", href} -> href
            {"src", src} -> src
            _ -> nil
          end)

        text when is_binary(text) ->
          String.trim(text)

        _ ->
          nil
      end

    if url do
      resolve_url(url, config.search_url)
    end
  end

  defp resolve_url(url, base_url) do
    cond do
      String.starts_with?(url, "http://") or String.starts_with?(url, "https://") ->
        url

      String.starts_with?(url, "//") ->
        "https:" <> url

      String.starts_with?(url, "/") ->
        uri = URI.parse(base_url)
        "#{uri.scheme}://#{uri.host}#{url}"

      true ->
        url
    end
  end

  defp extract_text(element) do
    case element do
      {_tag, _attrs, children} ->
        children
        |> Enum.map_join(" ", &extract_text/1)
        |> String.trim()
        |> String.replace(~r/\s+/, " ")

      text when is_binary(text) ->
        String.trim(text)

      _ ->
        ""
    end
  end

  @doc """
  Selects elements from an HTML document using XPath-like CSS selectors.

  Since Floki uses CSS selectors, this function converts common XPath patterns
  to CSS selectors where possible, or uses Floki's find function directly.
  """
  @spec xpath_select(any(), String.t() | nil) :: list()
  def xpath_select(_document, nil), do: []
  def xpath_select(_document, ""), do: []

  def xpath_select(document, xpath) do
    selector = xpath_to_css(xpath)
    Floki.find(document, selector)
  end

  defp xpath_to_css(xpath) do
    xpath
    |> String.trim()
    |> convert_xpath_to_css()
  end

  defp convert_xpath_to_css(xpath) do
    cond do
      String.starts_with?(xpath, ".//") ->
        xpath |> String.replace_prefix(".//", "") |> convert_xpath_segment()

      String.starts_with?(xpath, "//") ->
        xpath |> String.replace_prefix("//", "") |> convert_xpath_segment()

      String.starts_with?(xpath, "./") ->
        xpath |> String.replace_prefix("./", "") |> convert_xpath_segment()

      String.starts_with?(xpath, "/") ->
        xpath |> String.replace_prefix("/", "") |> convert_xpath_segment()

      true ->
        convert_xpath_segment(xpath)
    end
  end

  defp convert_xpath_segment(segment) do
    segment
    |> String.replace("/@href", "")
    |> String.replace("/@src", "")
    |> String.replace("/text()", "")
    |> String.replace(~r/^\.?\/@/, "")
    |> String.replace(~r/\[(\d+)\]/, ":nth-child(\\1)")
    |> convert_contains_class()
    |> String.replace(~r/\[@class="([^"]+)"\]/, ".\\1")
    |> String.replace(~r/\[@([^=\]]+)="([^"]+)"\]/, "[\\1=\"\\2\"]")
    |> String.replace(~r/\[@([^\]]+)\]/, "[\\1]")
    |> String.replace("/", " ")
    |> String.trim()
  end

  defp convert_contains_class(segment) do
    Regex.replace(~r/\[contains\(@class,\s*"([^"]+)"\)\]/, segment, fn _, class_part ->
      "[class*=\"#{class_part}\"]"
    end)
  end

  defp pad_list(list, target_length, default) do
    current_length = length(list)

    if current_length >= target_length do
      list
    else
      list ++ List.duplicate(default, target_length - current_length)
    end
  end
end
