defmodule ParserBenchmark do
  @moduledoc false
  def run do
    apkmirror_html = load_cassette_body("test/cassettes/apkmirror_osm.json")
    fdroid_html = load_cassette_body("test/cassettes/fdroid_elixir.json")

    iterations = 100

    IO.puts("=== Benchmark: Floki vs LazyHTML (#{iterations} iterations) ===\n")

    # APKMirror parsing
    IO.puts("APKMirror HTML (#{byte_size(apkmirror_html)} bytes):")
    apkmirror_floki = measure("Floki", iterations, fn -> parse_apkmirror_floki(apkmirror_html) end)
    apkmirror_lazy = measure("LazyHTML", iterations, fn -> parse_apkmirror_lazy(apkmirror_html) end)
    speedup = apkmirror_floki / apkmirror_lazy
    IO.puts("  Speedup: #{format_speedup(speedup)}x\n")

    # F-Droid parsing
    IO.puts("F-Droid HTML (#{byte_size(fdroid_html)} bytes):")
    fdroid_floki = measure("Floki", iterations, fn -> parse_fdroid_floki(fdroid_html) end)
    fdroid_lazy = measure("LazyHTML", iterations, fn -> parse_fdroid_lazy(fdroid_html) end)
    speedup = fdroid_floki / fdroid_lazy
    IO.puts("  Speedup: #{format_speedup(speedup)}x\n")
  end

  defp load_cassette_body(path) do
    path
    |> File.read!()
    |> Jason.decode!()
    |> get_in(["interactions", Access.at(0), "response", "body"])
  end

  defp measure(name, iterations, fun) do
    {time, _} = :timer.tc(fn -> Enum.each(1..iterations, fn _ -> fun.() end) end)
    time_us = time / iterations
    IO.puts("  #{name}: #{format_time(time_us)}")
    time_us
  end

  defp format_time(us) when us < 1000, do: "#{:erlang.float_to_binary(us, decimals: 2)} µs"
  defp format_time(ms) when ms < 1000, do: "#{:erlang.float_to_binary(ms, decimals: 2)} ms"
  defp format_time(s), do: "#{:erlang.float_to_binary(s / 1000, decimals: 2)} s"

  defp format_speedup(s) when s > 1, do: "#{:erlang.float_to_binary(s, decimals: 2)}x faster"
  defp format_speedup(s), do: "#{:erlang.float_to_binary(1 / s, decimals: 2)}x slower"

  # APKMirror parsing with Floki
  defp parse_apkmirror_floki(html) do
    {:ok, document} = Floki.parse_document(html)

    document
    |> Floki.find("#content div.listWidget > div > div.appRow")
    |> Enum.map(fn row ->
      link = row |> Floki.find("h5 a") |> List.first()
      url = link |> Floki.attribute("href") |> List.first()
      title = Floki.text(link)
      thumbnail = row |> Floki.find("img") |> Floki.attribute("src") |> List.first()
      {url, title, thumbnail}
    end)
  end

  # APKMirror parsing with LazyHTML
  defp parse_apkmirror_lazy(html) do
    html
    |> LazyHTML.from_document()
    |> LazyHTML.query("div#content div.listWidget > div > div.appRow")
    |> Enum.map(fn row ->
      link = LazyHTML.query(row, "h5 a")
      url = link |> LazyHTML.attribute("href") |> then(&"https://www.apkmirror.com#{&1}#downloads")
      title = LazyHTML.text(link)
      thumbnail = row |> LazyHTML.query("img") |> LazyHTML.attribute("src") |> then(&"https://www.apkmirror.com#{&1}")
      {url, title, thumbnail}
    end)
  end

  # F-Droid parsing with Floki
  defp parse_fdroid_floki(html) do
    {:ok, document} = Floki.parse_document(html)

    document
    |> Floki.find("a.package-header")
    |> Enum.map(fn row ->
      url = row |> Floki.attribute("href") |> List.first()
      title = row |> Floki.find("div.package-name") |> Floki.text() |> String.trim()
      summary = row |> Floki.find("span.package-summary") |> Floki.text() |> String.trim()
      license = row |> Floki.find("span.package-license") |> Floki.text() |> String.trim()
      thumbnail = row |> Floki.find("img.package-icon") |> Floki.attribute("src") |> List.first()
      {url, title, summary, license, thumbnail}
    end)
  end

  # F-Droid parsing with LazyHTML
  defp parse_fdroid_lazy(html) do
    html
    |> LazyHTML.from_document()
    |> LazyHTML.query("a.package-header")
    |> Enum.map(fn row ->
      url = row |> LazyHTML.attribute("href") |> List.first()
      title = row |> LazyHTML.query("h4.package-name") |> LazyHTML.text() |> String.trim()
      summary = row |> LazyHTML.query("span.package-summary") |> LazyHTML.text() |> String.trim()
      license = row |> LazyHTML.query("span.package-license") |> LazyHTML.text() |> String.trim()
      thumbnail = row |> LazyHTML.query("img.package-icon") |> LazyHTML.attribute("src") |> List.first()
      {url, title, summary, license, thumbnail}
    end)
  end
end

ParserBenchmark.run()
