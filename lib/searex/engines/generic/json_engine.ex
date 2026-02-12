defmodule Searex.Engines.Generic.JsonEngine do
  @moduledoc """
  A generic JSON engine that can be configured via YAML settings.

  This engine allows defining search engines that return JSON responses
  without writing custom code. Configuration is done through YAML settings.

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

  ### JSON Queries (JSONPath-like syntax using `/` separator)
  - `results_query` - Path to results array
  - `url_query` - Path to result URL
  - `url_prefix` - Prefix to prepend to URLs
  - `url_template` - URL template with `{field}` placeholders
  - `title_query` - Path to result title
  - `content_query` - Path to result content
  - `author_query` - Path to result author
  - `published_date_query` - Path to published date
  - `published_date_format` - Date format: "iso8601" (default), "unix_timestamp", "rfc2822"
  - `metadata_template` - Template string with `{field}` placeholders for metadata
  - `thumbnail_query` - Path to result thumbnail
  - `thumbnail_prefix` - Prefix to prepend to thumbnails
  - `suggestion_query` - Path to suggestions

  ### Result Type
  - `result_type` - Controls which struct is built: "search_result" (default), "image", "package"

  ### Image-specific queries (when result_type: image)
  - `img_src_query` - Path to full image URL
  - `width_query` - Path to image width
  - `height_query` - Path to image height

  ### Package-specific queries (when result_type: package)
  - `package_name_query` - Path to package name
  - `version_query` - Path to package version
  - `licenses_query` - Path to licenses
  - `keywords_query` - Path to keywords
  - `maintainers_query` - Path to maintainers
  - `repository_query` - Path to repository URL

  ### Response Processing
  - `title_html_to_text` - Strip HTML from titles (default: false)
  - `content_html_to_text` - Strip HTML from content (default: false)

  ## Example YAML Configuration

      - name: mdn
        engine: json_engine
        paging: true
        search_url: https://developer.mozilla.org/api/v1/search?q={query}&page={pageno}
        results_query: documents
        url_query: mdn_url
        url_prefix: https://developer.mozilla.org
        title_query: title
        content_query: summary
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
          results_query: String.t() | nil,
          url_query: String.t() | nil,
          url_prefix: String.t(),
          url_template: String.t() | nil,
          title_query: String.t() | nil,
          content_query: String.t() | nil,
          author_query: String.t() | nil,
          published_date_query: String.t() | nil,
          published_date_format: String.t() | nil,
          metadata_template: String.t() | nil,
          thumbnail_query: String.t() | nil,
          thumbnail_prefix: String.t(),
          suggestion_query: String.t() | nil,
          result_type: String.t(),
          img_src_query: String.t() | nil,
          width_query: String.t() | nil,
          height_query: String.t() | nil,
          package_name_query: String.t() | nil,
          version_query: String.t() | nil,
          licenses_query: String.t() | nil,
          keywords_query: String.t() | nil,
          maintainers_query: String.t() | nil,
          repository_query: String.t() | nil,
          title_html_to_text: boolean(),
          content_html_to_text: boolean(),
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
    results_query: nil,
    url_query: nil,
    url_prefix: "",
    url_template: nil,
    title_query: nil,
    content_query: nil,
    author_query: nil,
    published_date_query: nil,
    published_date_format: nil,
    metadata_template: nil,
    thumbnail_query: nil,
    thumbnail_prefix: "",
    suggestion_query: nil,
    result_type: "search_result",
    img_src_query: nil,
    width_query: nil,
    height_query: nil,
    package_name_query: nil,
    version_query: nil,
    licenses_query: nil,
    keywords_query: nil,
    maintainers_query: nil,
    repository_query: nil,
    title_html_to_text: false,
    content_html_to_text: false,
    categories: [],
    shortcut: nil,
    timeout: 3.0,
    lang_all: "en"
  }

  @doc """
  Creates a new JSON engine configuration from a map.
  """
  @spec new(map()) :: config()
  def new(opts) when is_map(opts) do
    Map.merge(@default_config, normalize_config(opts))
  end

  @doc """
  Builds the request for the JSON engine.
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
  Parses the JSON response and extracts results.
  """
  @spec response(config(), any()) :: list(SearchResult.t())
  def response(config, body) when is_map(body) or is_list(body) do
    results = extract_results(config, body)
    suggestions = extract_suggestions(config, body)

    parsed_results =
      results
      |> Enum.map(&extract_result(config, &1))
      |> Enum.reject(&is_nil/1)

    parsed_results ++ suggestions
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
      {"accept", "application/json"},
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

  defp extract_results(config, body) do
    case config.results_query do
      nil -> if is_list(body), do: body, else: [body]
      "" -> if is_list(body), do: body, else: [body]
      query_path -> body |> json_query(query_path) |> List.wrap() |> List.flatten()
    end
  end

  defp extract_result(config, result) do
    fields = %{
      url: extract_field(result, config.url_query),
      title: extract_field(result, config.title_query) |> maybe_strip_html(config.title_html_to_text),
      content: extract_field(result, config.content_query) |> maybe_strip_html(config.content_html_to_text),
      author: extract_field(result, config.author_query),
      published_date: extract_field(result, config.published_date_query),
      thumbnail: extract_thumbnail(result, config),
      img_src: extract_field(result, config[:img_src_query]),
      width: extract_field(result, config[:width_query]),
      height: extract_field(result, config[:height_query]),
      package_name: extract_field(result, config[:package_name_query]),
      version: extract_field(result, config[:version_query]),
      licenses: extract_field(result, config[:licenses_query]),
      keywords: extract_field(result, config[:keywords_query]),
      maintainers: extract_field(result, config[:maintainers_query]),
      repository: extract_field(result, config[:repository_query]),
      raw: result
    }

    ResultBuilder.build(fields, config)
  end

  defp extract_thumbnail(result, config) do
    case extract_field(result, config.thumbnail_query) do
      nil -> nil
      thumbnail -> config.thumbnail_prefix <> to_string(thumbnail)
    end
  end

  defp extract_suggestions(config, body) do
    case config.suggestion_query do
      nil ->
        []

      "" ->
        []

      query_path ->
        body
        |> json_query(query_path)
        |> List.wrap()
        |> Enum.map(fn suggestion ->
          %SearchResult{
            suggestion: to_string(suggestion),
            engine: config[:name] || "json_engine"
          }
        end)
    end
  end

  defp extract_field(_result, nil), do: nil
  defp extract_field(_result, ""), do: nil

  defp extract_field(result, query_path) do
    case json_query(result, query_path) do
      [value | _] -> value
      value when not is_list(value) -> value
      _ -> nil
    end
  end

  @doc """
  Queries JSON data using a path-like syntax.

  The query string is a `/` separated path of JSON keys.
  Supports `$` suffix for accessing text content in nested structures.

  ## Examples

      iex> json_query(%{"a" => %{"b" => "value"}}, "a/b")
      "value"

      iex> json_query(%{"items" => [%{"name" => "first"}]}, "items/name")
      ["first"]
  """
  @spec json_query(any(), String.t()) :: any()
  def json_query(data, query_string) do
    query_string
    |> parse_query_path()
    |> do_query(data)
  end

  defp parse_query_path(query_string) do
    query_string
    |> String.split("/")
    |> Enum.reject(&(&1 == ""))
  end

  defp do_query([], data), do: data

  defp do_query([key | rest], data) when is_map(data) do
    case Map.get(data, key) || Map.get(data, String.to_atom(key)) do
      nil -> nil
      value -> do_query(rest, value)
    end
  end

  defp do_query(path, data) when is_list(data) do
    data
    |> Enum.map(&do_query(path, &1))
    |> Enum.reject(&is_nil/1)
    |> List.flatten()
  end

  defp do_query(_path, _data), do: nil

  defp maybe_strip_html(nil, _), do: nil
  defp maybe_strip_html(text, true), do: strip_html(text)
  defp maybe_strip_html(text, false), do: text
  defp maybe_strip_html(text, _), do: text

  defp strip_html(html) when is_binary(html) do
    html
    |> Floki.parse_document!()
    |> Floki.text()
    |> String.trim()
  end

  defp strip_html(other), do: to_string(other)
end
