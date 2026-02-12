defmodule Searex.Engines.Generic.HtmlEngine do
  @moduledoc """
  A generic HTML engine using LazyHTML for CSS selector-based extraction.

  This engine allows defining search engines that return HTML responses
  and use CSS selectors to extract results, without writing custom code.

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

  ### CSS Selectors
  - `results_selector` - CSS selector for result containers
  - `url_selector` - CSS selector for result URL (use @attr suffix for attributes)
  - `url_template` - URL template with `{field}` placeholders
  - `title_selector` - CSS selector for result title
  - `content_selector` - CSS selector for result content/description
  - `author_selector` - CSS selector for result author
  - `published_date_selector` - CSS selector for published date
  - `published_date_format` - Date format: "iso8601" (default), "unix_timestamp", "rfc2822"
  - `metadata_template` - Template string with `{field}` placeholders for metadata
  - `thumbnail_selector` - CSS selector for thumbnail URL
  - `suggestion_selector` - CSS selector for search suggestions

  ### Result Type
  - `result_type` - Controls which struct is built: "search_result" (default), "image", "package"

  ### Image-specific selectors (when result_type: image)
  - `img_src_selector` - CSS selector for full image URL
  - `width_selector` - CSS selector for image width
  - `height_selector` - CSS selector for image height

  ### Package-specific selectors (when result_type: package)
  - `package_name_selector` - CSS selector for package name
  - `version_selector` - CSS selector for package version
  - `licenses_selector` - CSS selector for licenses
  - `keywords_selector` - CSS selector for keywords

  ### Attribute Extraction
  Use `@attr` suffix to extract attributes instead of text:
  - `a@href` - extracts href attribute from <a> elements
  - `img@src` - extracts src attribute from <img> elements

  ## Example YAML Configuration

      - name: fdroid
        engine: html_engine
        paging: true
        search_url: https://search.f-droid.org/?q={query}&page={pageno}&lang=
        results_selector: a.package-header
        url_selector: "@href"
        title_selector: h4.package-name
        content_selector: span.package-summary
        thumbnail_selector: img.package-icon@src
        categories: [files, apps]
  """

  alias Searex.Engines.Generic.ResultBuilder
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
          results_selector: String.t() | nil,
          url_selector: String.t() | nil,
          url_template: String.t() | nil,
          title_selector: String.t() | nil,
          content_selector: String.t() | nil,
          author_selector: String.t() | nil,
          published_date_selector: String.t() | nil,
          published_date_format: String.t() | nil,
          metadata_template: String.t() | nil,
          thumbnail_selector: String.t() | nil,
          suggestion_selector: String.t() | nil,
          result_type: String.t(),
          img_src_selector: String.t() | nil,
          width_selector: String.t() | nil,
          height_selector: String.t() | nil,
          package_name_selector: String.t() | nil,
          version_selector: String.t() | nil,
          licenses_selector: String.t() | nil,
          keywords_selector: String.t() | nil,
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
    results_selector: nil,
    url_selector: nil,
    url_template: nil,
    title_selector: nil,
    content_selector: nil,
    author_selector: nil,
    published_date_selector: nil,
    published_date_format: nil,
    metadata_template: nil,
    thumbnail_selector: nil,
    suggestion_selector: nil,
    result_type: "search_result",
    img_src_selector: nil,
    width_selector: nil,
    height_selector: nil,
    package_name_selector: nil,
    version_selector: nil,
    licenses_selector: nil,
    keywords_selector: nil,
    categories: [],
    shortcut: nil,
    timeout: 3.0,
    lang_all: "en"
  }

  @doc """
  Creates a new HTML engine configuration from a map.
  """
  @spec new(map()) :: config()
  def new(opts) when is_map(opts) do
    Map.merge(@default_config, normalize_config(opts))
  end

  @doc """
  Builds the request for the HTML engine.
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
  Parses the HTML response and extracts results using CSS selectors via LazyHTML.
  """
  @spec response(config(), String.t()) :: list(SearchResult.t())
  def response(config, body) when is_binary(body) do
    document = LazyHTML.from_document(body)
    results = extract_results(config, document)
    suggestions = extract_suggestions(config, document)
    results ++ suggestions
  end

  def response(_config, _body), do: []

  defp normalize_config(opts) do
    opts
    |> Map.new(fn {k, v} -> {normalize_key(k), v} end)
    |> convert_xpath_to_css_config()
  end

  defp convert_xpath_to_css_config(opts) do
    Map.new(opts, fn
      {:results_xpath, v} -> {:results_selector, xpath_to_css(v)}
      {:url_xpath, v} -> {:url_selector, xpath_to_css(v)}
      {:title_xpath, v} -> {:title_selector, xpath_to_css(v)}
      {:content_xpath, v} -> {:content_selector, xpath_to_css(v)}
      {:thumbnail_xpath, v} -> {:thumbnail_selector, xpath_to_css(v)}
      {:suggestion_xpath, v} -> {:suggestion_selector, xpath_to_css(v)}
      {:author_xpath, v} -> {:author_selector, xpath_to_css(v)}
      {:published_date_xpath, v} -> {:published_date_selector, xpath_to_css(v)}
      {:img_src_xpath, v} -> {:img_src_selector, xpath_to_css(v)}
      {:width_xpath, v} -> {:width_selector, xpath_to_css(v)}
      {:height_xpath, v} -> {:height_selector, xpath_to_css(v)}
      {k, v} -> {k, v}
    end)
  end

  defp xpath_to_css(nil), do: nil
  defp xpath_to_css(""), do: ""

  defp xpath_to_css(xpath) do
    xpath
    |> String.replace(~r{^\.?//}, "")
    |> String.replace(~r{^\.?/}, "")
    |> convert_xpath_predicates()
    |> convert_xpath_attr()
    |> String.replace("/", " ")
    |> String.trim()
  end

  defp convert_xpath_predicates(s) do
    s
    |> String.replace(~r/\[@class="([^"]+)"\]/, ".\\1")
    |> String.replace(~r/\[contains\(@class,\s*"([^"]+)"\)\]/, "[class*=\"\\1\"]")
    |> String.replace(~r/\[@([^=\]]+)="([^"]+)"\]/, "[\\1=\"\\2\"]")
  end

  defp convert_xpath_attr(s) do
    cond do
      String.ends_with?(s, "/@href") ->
        String.replace_suffix(s, "/@href", "@href")

      String.ends_with?(s, "/@src") ->
        String.replace_suffix(s, "/@src", "@src")

      s == "./@href" or s == "@href" ->
        "@href"

      s == "./@src" or s == "@src" ->
        "@src"

      String.match?(s, ~r/\/@([a-zA-Z_-]+)$/) ->
        Regex.replace(~r/\/@([a-zA-Z_-]+)$/, s, "@\\1")

      true ->
        s
    end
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
    |> String.replace("{time_range}", "")
    |> String.replace("{safe_search}", "")
  end

  defp calculate_pageno(config, params) do
    page = params["pageno"] || 1
    (page - 1) * config.page_size + config.first_page_num
  end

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
    case config.results_selector do
      nil ->
        []

      "" ->
        []

      selector ->
        document
        |> LazyHTML.query(selector)
        |> Enum.map(&extract_result_from_container(config, &1))
        |> Enum.reject(&is_nil/1)
    end
  end

  defp extract_result_from_container(config, container) do
    fields = %{
      url: extract_value(container, config.url_selector, config),
      title: extract_text_value(container, config.title_selector),
      content: extract_text_value(container, config.content_selector),
      author: extract_text_value(container, config[:author_selector]),
      published_date: extract_text_value(container, config[:published_date_selector]),
      thumbnail: extract_value(container, config.thumbnail_selector, config),
      img_src: extract_value(container, config[:img_src_selector], config),
      width: extract_text_value(container, config[:width_selector]),
      height: extract_text_value(container, config[:height_selector]),
      package_name: extract_text_value(container, config[:package_name_selector]),
      version: extract_text_value(container, config[:version_selector]),
      licenses: extract_text_value(container, config[:licenses_selector]),
      keywords: extract_text_value(container, config[:keywords_selector])
    }

    # Resolve relative URLs
    fields =
      fields
      |> resolve_field_url(:url, config.search_url)
      |> resolve_field_url(:thumbnail, config.search_url)
      |> resolve_field_url(:img_src, config.search_url)

    ResultBuilder.build(fields, config)
  end

  defp resolve_field_url(fields, key, base_url) do
    case Map.get(fields, key) do
      nil -> fields
      url -> Map.put(fields, key, resolve_url(url, base_url))
    end
  end

  defp extract_value(_container, nil, _config), do: nil
  defp extract_value(_container, "", _config), do: nil

  defp extract_value(container, selector, _config) do
    {css_selector, attr} = parse_selector_with_attr(selector)

    case attr do
      nil ->
        container
        |> query_or_self(css_selector)
        |> LazyHTML.attribute("href")
        |> List.first()

      attr_name ->
        container
        |> query_or_self(css_selector)
        |> LazyHTML.attribute(attr_name)
        |> List.first()
    end
  end

  defp extract_text_value(_container, nil), do: nil
  defp extract_text_value(_container, ""), do: nil

  defp extract_text_value(container, selector) do
    {css_selector, attr} = parse_selector_with_attr(selector)

    case attr do
      nil ->
        container
        |> query_or_self(css_selector)
        |> LazyHTML.text()
        |> String.trim()

      attr_name ->
        container
        |> query_or_self(css_selector)
        |> LazyHTML.attribute(attr_name)
        |> List.first()
    end
  end

  defp query_or_self(element, ""), do: element
  defp query_or_self(element, "."), do: element
  defp query_or_self(element, selector), do: LazyHTML.query(element, selector)

  defp parse_selector_with_attr(selector) do
    case Regex.run(~r/^(.*)@([a-zA-Z_-]+)$/, selector) do
      [_, css_part, attr] ->
        css = String.trim(css_part)
        {if(css == "", do: ".", else: css), attr}

      nil ->
        {selector, nil}
    end
  end

  defp extract_suggestions(config, document) do
    case config.suggestion_selector do
      nil ->
        []

      "" ->
        []

      selector ->
        document
        |> LazyHTML.query(selector)
        |> Enum.map(fn el ->
          %SearchResult{
            suggestion: el |> LazyHTML.text() |> String.trim(),
            engine: config[:name] || "html_engine"
          }
        end)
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
end
