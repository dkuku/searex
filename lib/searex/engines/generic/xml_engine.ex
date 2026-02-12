defmodule Searex.Engines.Generic.XmlEngine do
  @moduledoc """
  A generic XML engine that can be configured via YAML settings.

  This engine allows defining search engines that return XML responses
  and use XPath selectors to extract results, using SweetXml for parsing.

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

  ### XPath Selectors (for XML)
  - `results_xpath` - XPath to select result containers
  - `url_xpath` - XPath to extract result URL
  - `url_template` - URL template with `{field}` placeholders
  - `title_xpath` - XPath to extract result title
  - `content_xpath` - XPath to extract result content/description
  - `author_xpath` - XPath to extract result author
  - `published_xpath` - XPath to extract published date
  - `published_date_format` - Date format: "iso8601" (default), "unix_timestamp", "rfc2822"
  - `metadata_template` - Template string with `{field}` placeholders for metadata
  - `thumbnail_xpath` - XPath to extract thumbnail URL
  - `suggestion_xpath` - XPath to extract search suggestions

  ### Result Type
  - `result_type` - Controls which struct is built: "search_result" (default), "image", "package"

  ### Image-specific xpaths (when result_type: image)
  - `img_src_xpath` - XPath to full image URL
  - `width_xpath` - XPath to image width
  - `height_xpath` - XPath to image height

  ### Package-specific xpaths (when result_type: package)
  - `package_name_xpath` - XPath to package name
  - `version_xpath` - XPath to package version
  - `licenses_xpath` - XPath to licenses
  - `keywords_xpath` - XPath to keywords

  ## Example YAML Configuration

      - name: arxiv
        engine: xml_engine
        paging: true
        search_url: http://export.arxiv.org/api/query?search_query=all:{query}&start={pageno}&max_results=10
        results_xpath: //entry
        url_xpath: ./id/text()
        title_xpath: ./title/text()
        content_xpath: ./summary/text()
        published_xpath: ./published/text()
  """

  import SweetXml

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
          results_xpath: String.t() | nil,
          url_xpath: String.t() | nil,
          url_template: String.t() | nil,
          title_xpath: String.t() | nil,
          content_xpath: String.t() | nil,
          author_xpath: String.t() | nil,
          published_xpath: String.t() | nil,
          published_date_format: String.t() | nil,
          metadata_template: String.t() | nil,
          thumbnail_xpath: String.t() | nil,
          suggestion_xpath: String.t() | nil,
          result_type: String.t(),
          img_src_xpath: String.t() | nil,
          width_xpath: String.t() | nil,
          height_xpath: String.t() | nil,
          package_name_xpath: String.t() | nil,
          version_xpath: String.t() | nil,
          licenses_xpath: String.t() | nil,
          keywords_xpath: String.t() | nil,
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
    url_template: nil,
    title_xpath: nil,
    content_xpath: nil,
    author_xpath: nil,
    published_xpath: nil,
    published_date_format: nil,
    metadata_template: nil,
    thumbnail_xpath: nil,
    suggestion_xpath: nil,
    result_type: "search_result",
    img_src_xpath: nil,
    width_xpath: nil,
    height_xpath: nil,
    package_name_xpath: nil,
    version_xpath: nil,
    licenses_xpath: nil,
    keywords_xpath: nil,
    categories: [],
    shortcut: nil,
    timeout: 3.0,
    lang_all: "en"
  }

  @doc """
  Creates a new XML engine configuration from a map.
  """
  @spec new(map()) :: config()
  def new(opts) when is_map(opts) do
    Map.merge(@default_config, normalize_config(opts))
  end

  @doc """
  Builds the request for the XML engine.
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
  Parses the XML response and extracts results using XPath selectors.
  """
  @spec response(config(), String.t()) :: list(SearchResult.t())
  def response(config, body) when is_binary(body) do
    doc = SweetXml.parse(body)
    results = extract_results(config, doc)
    suggestions = extract_suggestions(config, doc)
    results ++ suggestions
  rescue
    _ -> []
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
      {"accept", "application/xml, text/xml, application/atom+xml"},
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

  defp extract_results(config, doc) do
    case config.results_xpath do
      nil ->
        []

      "" ->
        []

      results_xpath ->
        xpath_charlist = to_charlist(results_xpath)

        doc
        |> xpath(~x"#{xpath_charlist}"l)
        |> Enum.map(&extract_result_from_node(config, &1))
        |> Enum.reject(&is_nil/1)
    end
  end

  defp extract_result_from_node(config, node) do
    fields = %{
      url: extract_xpath_text(node, config.url_xpath),
      title: extract_xpath_text(node, config.title_xpath),
      content: extract_xpath_text(node, config.content_xpath),
      author: extract_xpath_text(node, config[:author_xpath]),
      published_date: extract_xpath_text(node, config.published_xpath),
      thumbnail: extract_xpath_text(node, config.thumbnail_xpath),
      img_src: extract_xpath_text(node, config[:img_src_xpath]),
      width: extract_xpath_text(node, config[:width_xpath]),
      height: extract_xpath_text(node, config[:height_xpath]),
      package_name: extract_xpath_text(node, config[:package_name_xpath]),
      version: extract_xpath_text(node, config[:version_xpath]),
      licenses: extract_xpath_text(node, config[:licenses_xpath]),
      keywords: extract_xpath_text(node, config[:keywords_xpath])
    }

    # Clean up text fields
    fields =
      Map.new(fields, fn
        {k, v} when is_binary(v) -> {k, clean_text(v)}
        {k, v} when is_list(v) -> {k, v |> to_string() |> clean_text()}
        pair -> pair
      end)

    ResultBuilder.build(fields, config)
  end

  defp extract_xpath_text(_node, nil), do: nil
  defp extract_xpath_text(_node, ""), do: nil

  defp extract_xpath_text(node, xpath_str) do
    xpath_charlist = to_charlist(xpath_str)

    try do
      result = xpath(node, ~x"#{xpath_charlist}"s)
      if result == "", do: nil, else: result
    rescue
      _ -> nil
    end
  end

  defp extract_suggestions(config, doc) do
    case config.suggestion_xpath do
      nil ->
        []

      "" ->
        []

      xpath_str ->
        xpath_charlist = to_charlist(xpath_str)

        try do
          doc
          |> xpath(~x"#{xpath_charlist}"ls)
          |> Enum.map(fn suggestion ->
            %SearchResult{
              suggestion: clean_text(suggestion),
              engine: config[:name] || "xml_engine"
            }
          end)
        rescue
          _ -> []
        end
    end
  end

  defp clean_text(text) when is_binary(text) do
    text
    |> String.trim()
    |> String.replace(~r/\s+/, " ")
  end

  defp clean_text(text) when is_list(text), do: text |> to_string() |> clean_text()
  defp clean_text(_), do: ""
end
