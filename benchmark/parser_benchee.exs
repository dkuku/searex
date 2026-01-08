defmodule ParserBenchee do
  @moduledoc false
  def run do
    apkmirror_html = load_cassette_body("test/cassettes/apkmirror_osm.json")
    fdroid_html = load_cassette_body("test/cassettes/fdroid_elixir.json")

    benchee_options = [
      time: 1,
      warmup: 0.1,
      memory_time: 1,
      reduction_time: 1
    ]

    IO.puts("=== Benchee Benchmark: Floki vs LazyHTML ===\n")

    # APKMirror parsing
    IO.puts("APKMirror HTML (#{byte_size(apkmirror_html)} bytes):")

    Benchee.run(
      %{
        "Floki" => fn -> parse_apkmirror_floki(apkmirror_html) end,
        "LazyHTML" => fn -> parse_apkmirror_lazy(apkmirror_html) end
      },
      benchee_options
    )

    IO.puts("\n")

    # F-Droid parsing
    IO.puts("F-Droid HTML (#{byte_size(fdroid_html)} bytes):")

    Benchee.run(
      %{
        "Floki" => fn -> parse_fdroid_floki(fdroid_html) end,
        "LazyHTML" => fn -> parse_fdroid_lazy(fdroid_html) end
      },
      benchee_options
    )
  end

  defp load_cassette_body(path) do
    path
    |> File.read!()
    |> Jason.decode!()
    |> get_in(["interactions", Access.at(0), "response", "body"])
  end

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

ParserBenchee.run()
