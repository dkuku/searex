defmodule Searex.Engines.Generic.ResultBuilder do
  @moduledoc """
  Shared logic for building different result types from extracted field maps.

  Used by json_engine, html_engine, and xml_engine to construct the appropriate
  result struct (SearchResult, Image, or Package) based on engine configuration.
  """

  alias Searex.Results.Image
  alias Searex.Results.Package
  alias Searex.Results.SearchResult

  @doc """
  Builds a result struct from extracted fields and engine configuration.

  ## Parameters

  - `fields` - Map of extracted field values (url, title, content, author, etc.)
  - `config` - Engine configuration map containing result_type, metadata_template, etc.

  ## Result Types

  - `:search_result` (default) - Returns `%SearchResult{}`
  - `:image` - Returns `%Image{}`
  - `:package` - Returns `%Package{}`
  """
  @spec build(map(), map()) :: SearchResult.t() | Image.t() | Package.t() | nil
  def build(fields, config) do
    result_type = config[:result_type] || "search_result"
    engine_name = config[:name] || "unknown"

    url = build_url(fields, config)
    return_nil_if_missing(url, fields[:title], fn ->
      do_build(result_type, fields, config, url, engine_name)
    end)
  end

  defp return_nil_if_missing(nil, _title, _fun), do: nil
  defp return_nil_if_missing(_url, nil, _fun), do: nil
  defp return_nil_if_missing(_url, "", _fun), do: nil
  defp return_nil_if_missing(_url, _title, fun), do: fun.()

  defp do_build("search_result", fields, config, url, engine_name) do
    %SearchResult{
      url: url,
      title: to_str(fields[:title]),
      content: to_str(fields[:content] || ""),
      author: to_str_or_nil(fields[:author]),
      published_date: parse_date(fields[:published_date], config[:published_date_format]),
      metadata: build_metadata(fields, config),
      thumbnail: to_str_or_nil(fields[:thumbnail]),
      engine: engine_name
    }
  end

  defp do_build("image", fields, config, url, engine_name) do
    %Image{
      url: url,
      name: to_str(fields[:title]),
      img_src: to_str_or_nil(fields[:img_src]),
      thumbnail: to_str_or_nil(fields[:thumbnail]),
      width: to_int_or_nil(fields[:width]),
      height: to_int_or_nil(fields[:height]),
      creators: build_creators(fields[:author]),
      published_date: parse_date(fields[:published_date], config[:published_date_format]),
      metadata: build_metadata(fields, config),
      engine: engine_name
    }
  end

  defp do_build("package", fields, config, url, engine_name) do
    %Package{
      url: url,
      name: to_str(fields[:package_name] || fields[:title]),
      description: to_str(fields[:content] || ""),
      version: to_str_or_nil(fields[:version]),
      licenses: to_list(fields[:licenses]),
      maintainers: to_list(fields[:maintainers]),
      keywords: to_list(fields[:keywords]),
      repository: to_str_or_nil(fields[:repository]),
      published_date: parse_date(fields[:published_date], config[:published_date_format]),
      metadata: build_metadata(fields, config),
      engine: engine_name
    }
  end

  defp do_build(_unknown, fields, config, url, engine_name) do
    do_build("search_result", fields, config, url, engine_name)
  end

  @doc """
  Builds a URL from fields using url_template or direct url field.

  If `url_template` is configured, interpolates field values into the template.
  Otherwise uses the `url` field directly, optionally prepending `url_prefix`.
  """
  @spec build_url(map(), map()) :: String.t() | nil
  def build_url(fields, config) do
    case config[:url_template] do
      nil -> apply_url_prefix(fields[:url], config[:url_prefix])
      "" -> apply_url_prefix(fields[:url], config[:url_prefix])
      template -> interpolate_template(template, fields)
    end
  end

  @doc """
  Builds metadata string from a template and extracted fields.

  Template uses `{field_name}` placeholders that get replaced with values
  from the raw result data. Missing fields are replaced with empty strings.

  ## Examples

      iex> build_metadata(%{language: "Elixir", stars: 1000}, %{metadata_template: "{language} | Stars: {stars}"})
      "Elixir | Stars: 1000"
  """
  @spec build_metadata(map(), map()) :: String.t() | nil
  def build_metadata(fields, config) do
    case config[:metadata_template] do
      nil -> to_str_or_nil(fields[:metadata])
      "" -> to_str_or_nil(fields[:metadata])
      template -> interpolate_template(template, fields[:raw] || fields)
    end
  end

  @doc """
  Interpolates `{field}` placeholders in a template string with values from a map.

  Supports nested field access via `/` separator (e.g., `{owner/login}`).
  Missing fields are replaced with empty strings.
  """
  @spec interpolate_template(String.t(), map()) :: String.t()
  def interpolate_template(template, fields) when is_map(fields) do
    Regex.replace(~r/\{([^}]+)\}/, template, fn _match, key ->
      value = get_nested_field(fields, key)
      to_str(value || "")
    end)
  end

  def interpolate_template(template, _fields), do: template

  defp get_nested_field(data, key) when is_map(data) do
    case String.split(key, "/") do
      [single_key] ->
        Map.get(data, single_key) || Map.get(data, String.to_atom(single_key))

      path ->
        Enum.reduce_while(path, data, fn segment, acc ->
          case acc do
            %{} ->
              value = Map.get(acc, segment) || Map.get(acc, String.to_atom(segment))
              if value, do: {:cont, value}, else: {:halt, nil}

            _ ->
              {:halt, nil}
          end
        end)
    end
  end

  defp get_nested_field(_data, _key), do: nil

  @doc """
  Parses a date string using the specified format.

  Supported formats:
  - `"iso8601"` or `nil` - ISO 8601 format (default)
  - `"unix_timestamp"` - Unix timestamp (seconds since epoch)
  - `"rfc2822"` - RFC 2822 format (email dates)
  - Custom strftime-like format string
  """
  @spec parse_date(any(), String.t() | nil) :: DateTime.t() | nil
  def parse_date(nil, _format), do: nil
  def parse_date("", _format), do: nil
  def parse_date(%DateTime{} = dt, _format), do: dt

  def parse_date(value, "unix_timestamp") do
    case to_integer(value) do
      nil -> nil
      ts -> DateTime.from_unix!(ts)
    end
  end

  def parse_date(value, "rfc2822") do
    # Best-effort RFC 2822 parsing
    value
    |> to_str()
    |> parse_rfc2822()
  end

  def parse_date(value, _format) do
    # Default: try ISO 8601
    case DateTime.from_iso8601(to_str(value)) do
      {:ok, datetime, _offset} -> datetime
      _ -> nil
    end
  end

  defp parse_rfc2822(date_string) do
    # Strip day name prefix if present (e.g., "Mon, ")
    cleaned =
      date_string
      |> String.replace(~r/^[A-Za-z]{3},\s*/, "")
      |> String.trim()

    # Try to parse common RFC 2822 format: "12 Feb 2026 15:30:00 +0000"
    case Regex.run(
           ~r/^(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})\s*([+-]\d{4})?/,
           cleaned
         ) do
      [_, day, month_name, year, hour, minute, second | rest] ->
        month = month_name_to_number(month_name)
        offset = if rest != [], do: List.first(rest), else: "+0000"

        iso_string =
          "#{year}-#{pad(month)}-#{pad(String.to_integer(day))}T#{hour}:#{minute}:#{second}#{format_offset(offset)}"

        case DateTime.from_iso8601(iso_string) do
          {:ok, datetime, _} -> datetime
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp month_name_to_number(name) do
    %{
      "Jan" => 1, "Feb" => 2, "Mar" => 3, "Apr" => 4,
      "May" => 5, "Jun" => 6, "Jul" => 7, "Aug" => 8,
      "Sep" => 9, "Oct" => 10, "Nov" => 11, "Dec" => 12
    }
    |> Map.get(name, 1)
  end

  defp pad(n) when is_integer(n) and n < 10, do: "0#{n}"
  defp pad(n) when is_integer(n), do: "#{n}"

  defp format_offset(nil), do: "+00:00"
  defp format_offset(""), do: "+00:00"

  defp format_offset(offset) when is_binary(offset) do
    case Regex.run(~r/^([+-])(\d{2})(\d{2})$/, offset) do
      [_, sign, hours, minutes] -> "#{sign}#{hours}:#{minutes}"
      _ -> "+00:00"
    end
  end

  # Helpers

  defp apply_url_prefix(nil, _prefix), do: nil
  defp apply_url_prefix(url, nil), do: to_str(url)
  defp apply_url_prefix(url, ""), do: to_str(url)
  defp apply_url_prefix(url, prefix), do: prefix <> to_str(url)

  defp build_creators(nil), do: nil
  defp build_creators(author) when is_binary(author), do: [{author}]
  defp build_creators(_), do: nil

  defp to_str(nil), do: ""
  defp to_str(value) when is_binary(value), do: value
  defp to_str(value), do: "#{value}"

  defp to_str_or_nil(nil), do: nil
  defp to_str_or_nil(""), do: nil
  defp to_str_or_nil(value), do: to_str(value)

  defp to_int_or_nil(nil), do: nil
  defp to_int_or_nil(value) when is_integer(value), do: value

  defp to_int_or_nil(value) when is_binary(value) do
    case Integer.parse(value) do
      {n, _} -> n
      :error -> nil
    end
  end

  defp to_int_or_nil(value) when is_float(value), do: round(value)
  defp to_int_or_nil(_), do: nil

  defp to_integer(value) when is_integer(value), do: value
  defp to_integer(value) when is_float(value), do: round(value)

  defp to_integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {n, _} -> n
      :error -> nil
    end
  end

  defp to_integer(_), do: nil

  defp to_list(nil), do: []
  defp to_list(list) when is_list(list), do: list
  defp to_list(str) when is_binary(str), do: [str]
  defp to_list(_), do: []
end
