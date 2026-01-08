defmodule Searex.Cassette do
  @moduledoc false
  @cassette_dir "test/cassettes"

  defmacro with_cassette(name, do: block) do
    quote do
      cassette_path = Path.join(unquote(@cassette_dir), "#{unquote(name)}.json")

      if_result =
        if File.exists?(cassette_path) do
          Searex.Cassette.replay(cassette_path)
        else
          Searex.Cassette.record(cassette_path)
        end

      unquote(block)
    end
  end

  # Generate test definition for single engine with keyword options
  # Usage: test_cassette engine: MyEngine, search_term: "query" do ... end
  defmacro test_cassette([engine: engine, search_term: search_term], do: block) do
    engine_name = engine |> Macro.to_string() |> String.split(".") |> List.last()

    quote do
      test "#{unquote(engine_name)} searches for '#{unquote(search_term)}'" do
        engine = unquote(engine)
        query = unquote(search_term)

        engine_name = engine |> Module.split() |> List.last()
        cassette_name = String.replace("#{engine_name}/#{query}", " ", "_")

        with_cassette cassette_name do
          var!(engine) = engine
          var!(query) = query
          unquote(block)
        end
      end
    end
  end

  # Generate test definitions for engines (supports lists and single atoms)
  defmacro test_cassette(engines, query, do: block) do
    # Expand module attributes first
    expanded = Macro.expand(engines, __CALLER__)

    if is_list(expanded) do
      for engine <- expanded do
        engine_name = engine |> Macro.to_string() |> String.split(".") |> List.last()

        quote do
          test "#{unquote(engine_name)} searches for '#{unquote(query)}'" do
            engine = unquote(engine)
            query = unquote(query)

            engine_name = engine |> Module.split() |> List.last()
            cassette_name = String.replace("#{engine_name}/#{query}", " ", "_")

            with_cassette cassette_name do
              var!(engine) = engine
              var!(query) = query
              unquote(block)
            end
          end
        end
      end
    else
      # Single engine (atom)
      engine_name = expanded |> Macro.to_string() |> String.split(".") |> List.last()

      quote do
        test "#{unquote(engine_name)} searches for '#{unquote(query)}'" do
          query = unquote(query)

          engine_name = unquote(expanded) |> Module.split() |> List.last()
          cassette_name = String.replace("#{engine_name}/#{query}", " ", "_")

          with_cassette cassette_name do
            var!(engine) = unquote(expanded)
            var!(query) = query
            unquote(block)
          end
        end
      end
    end
  end

  def replay(cassette_path) do
    interactions = load_cassette(cassette_path)
    pid = self()
    :persistent_term.put({__MODULE__, pid}, {interactions, 0})

    stub_fn1 = fn _arg ->
      {interactions, idx} = :persistent_term.get({__MODULE__, pid})
      interaction = Enum.at(interactions, idx)
      :persistent_term.put({__MODULE__, pid}, {interactions, idx + 1})
      {:ok, build_response(interaction["response"])}
    end

    stub_fn2 = fn _arg, _arg2 ->
      {interactions, idx} = :persistent_term.get({__MODULE__, pid})
      interaction = Enum.at(interactions, idx)
      :persistent_term.put({__MODULE__, pid}, {interactions, idx + 1})
      {:ok, build_response(interaction["response"])}
    end

    for method <- [:get, :post], stub_fn <- [stub_fn1, stub_fn2] do
      Mimic.stub(Req, method, stub_fn)
    end
  end

  def record(cassette_path) do
    pid = self()
    :persistent_term.put({__MODULE__, pid}, [])

    create_stub = fn method, arity ->
      case arity do
        1 ->
          fn arg ->
            result = Mimic.call_original(Req, method, [arg])
            # Only record successful responses (2xx status)
            if success_response?(result) do
              record_interaction(pid, method, arg, result)
            end

            result
          end

        2 ->
          fn arg, arg2 ->
            result = Mimic.call_original(Req, method, [arg, arg2])
            # Only record successful responses (2xx status)
            if success_response?(result) do
              record_interaction(pid, method, [arg, arg2], result)
            end

            result
          end
      end
    end

    for method <- [:get, :post], arity <- [1, 2] do
      Mimic.stub(Req, method, create_stub.(method, arity))
    end

    ExUnit.Callbacks.on_exit(fn ->
      interactions = :persistent_term.get({__MODULE__, pid}, [])
      # Only save cassette if we have successful interactions
      if interactions != [] do
        save_cassette(cassette_path, interactions)
      end

      :persistent_term.erase({__MODULE__, pid})
    end)
  end

  defp success_response?({:ok, %{status: status}}) when status in 200..299, do: true
  defp success_response?(_), do: false

  defp record_interaction(pid, method, arg, result) do
    case result do
      {:ok, response} ->
        interactions = :persistent_term.get({__MODULE__, pid})
        interaction = build_interaction(method, arg, response)
        :persistent_term.put({__MODULE__, pid}, interactions ++ [interaction])

      _ ->
        :ok
    end
  end

  defp build_interaction(method, arg, response) do
    {url, headers, params, body} = extract_request_data(arg)

    %{
      "request" => %{
        "method" => method |> to_string() |> String.upcase(),
        "url" => url,
        "headers" => encode_headers(headers),
        "params" => params,
        "body" => body
      },
      "response" => %{
        "status" => response.status,
        "headers" => encode_headers(response.headers),
        "body" => response.body
      },
      "recorded_at" => DateTime.to_iso8601(DateTime.utc_now())
    }
  end

  defp extract_request_data(%Req.Request{} = req) do
    {URI.to_string(req.url), req.headers, nil, req.body}
  end

  defp extract_request_data(opts) when is_list(opts) do
    {opts[:url], opts[:headers], Map.new(opts[:params] || []), opts[:body] || opts[:json] || opts[:form]}
  end

  defp extract_request_data(url) when is_binary(url) do
    {url, %{}, nil, nil}
  end

  defp extract_request_data(%URI{} = uri) do
    {URI.to_string(uri), %{}, nil, nil}
  end

  defp encode_headers(nil), do: %{}
  defp encode_headers(headers) when is_map(headers), do: headers
  defp encode_headers(headers) when is_list(headers), do: Map.new(headers)

  defp build_response(data) do
    %Req.Response{
      status: data["status"],
      headers: data["headers"] || %{},
      body: data["body"]
    }
  end

  defp load_cassette(path) do
    path
    |> File.read!()
    |> Jason.decode!()
    |> Map.get("interactions", [])
  end

  defp save_cassette(path, interactions) do
    File.mkdir_p!(Path.dirname(path))
    # Convert any tuples to lists for JSON serialization
    sanitized = sanitize_for_json(interactions)
    content = Jason.encode!(%{"version" => "1.0", "interactions" => sanitized}, pretty: true)
    File.write!(path, content)
  end

  # Recursively convert tuples to lists for JSON serialization
  defp sanitize_for_json(data) when is_tuple(data) do
    data |> Tuple.to_list() |> sanitize_for_json()
  end

  defp sanitize_for_json(data) when is_map(data) do
    Map.new(data, fn {k, v} -> {k, sanitize_for_json(v)} end)
  end

  defp sanitize_for_json(data) when is_list(data) do
    Enum.map(data, &sanitize_for_json/1)
  end

  defp sanitize_for_json(data), do: data
end
