defmodule Searex.Http do
  @moduledoc """
  Standardized HTTP request helpers for search engines.

  Provides consistent request patterns with configurable timeouts,
  retries, and response handling.
  """

  alias Searex.EngineConfig

  @default_timeout 15_000
  @default_headers [{"user-agent", "Searex/1.0"}]

  @type response :: %{body: any(), status: integer(), request_url: String.t()}
  @type result :: {:ok, response()} | {:error, any()}

  def get(url, opts \\ []) do
    headers = Keyword.get(opts, :headers, [])
    params = Keyword.get(opts, :params, [])
    engine = Keyword.get(opts, :engine)
    timeout = get_timeout(opts, engine)

    request_opts = [
      url: url,
      headers: @default_headers ++ headers,
      params: params,
      receive_timeout: timeout
    ]

    case Req.get(request_opts) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, %{body: body, status: status, request_url: url}}

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp get_timeout(opts, nil), do: Keyword.get(opts, :timeout, @default_timeout)
  defp get_timeout(opts, engine), do: Keyword.get(opts, :timeout, EngineConfig.timeout(engine))

  def get_json(url, opts \\ []) do
    headers = Keyword.get(opts, :headers, [])
    new_opts = Keyword.put(opts, :headers, [{"accept", "application/json"} | headers])
    get(url, new_opts)
  end

  def post_json(url, body, opts \\ []) when is_map(body) do
    headers = Keyword.get(opts, :headers, [])
    engine = Keyword.get(opts, :engine)
    timeout = get_timeout(opts, engine)

    request_opts = [
      url: url,
      body: Jason.encode!(body),
      headers: @default_headers ++ [{"content-type", "application/json"} | headers],
      receive_timeout: timeout
    ]

    case Req.post(request_opts) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, %{body: body, status: status, request_url: url}}

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  def post_form(url, form_data, opts \\ []) when is_map(form_data) do
    headers = Keyword.get(opts, :headers, [])
    engine = Keyword.get(opts, :engine)
    timeout = get_timeout(opts, engine)

    request_opts = [
      url: url,
      form: form_data,
      headers: @default_headers ++ headers,
      receive_timeout: timeout
    ]

    case Req.post(request_opts) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, %{body: body, status: status, request_url: url}}

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  def build_url(base_url, path, params \\ []) do
    base_url
    |> URI.parse()
    |> Map.put(:path, path)
    |> Map.put(:query, URI.encode_query(params))
    |> URI.to_string()
  end
end
