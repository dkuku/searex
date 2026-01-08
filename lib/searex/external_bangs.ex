defmodule Searex.ExternalBangs do
  @moduledoc """
  Handles external bang commands using a trie-based search system.

  The database structure is a nested map where:
  - Each node can contain a @leaf_key for exact matches
  - Other keys represent partial matches leading to deeper nodes
  - Values are either URLs with placeholders or nested maps
  - URLs are stored with a rank separated by @definition_separator

  Example:
    %{
      "trie" => %{
        "exam" => %{
          "ple" => "//example.com/{query}\\0",
          <<16>> => "//wikipedia.org/wiki/{query}\\0"
        }
      }
    }
          TODO fix me
          cat bang.js  | jq '.[:5]'                             ✔    main-otp-28 
  [
  {
    "c": "Tech",
    "d": "www.01net.com",
    "r": 0,
    "s": "01net",
    "sc": "Downloads (apps)",
    "t": "01net",
    "u": "http://www.01net.com/recherche/recherche.php?searchstring={{{s}}}&chaine=home"
  },
  {
    "c": "Entertainment",
    "d": "www.bmw2002faq.com",
    "r": 3,
    "s": "BMW 2002 FAQ",
    "sc": "Forum",
    "t": "02faq",
    "u": "https://www.bmw2002faq.com/search/?q={{{s}}}"
  },
  {
    "c": "Entertainment",
    "d": "boxofficemojo.com",
    "r": 0,
    "s": "Box Office Mojo",
    "sc": "Movies",
    "t": "0bo",
    "u": "http://boxofficemojo.com/search/?q={{{s}}}"
  },
  {
    "c": "Online Services",
    "d": "0to255.com",
    "r": 4,
    "s": "0to255",
    "sc": "Tools",
    "t": "0to255",
    "u": "http://0to255.com/{{{s}}}"
  },
  {
    "c": "News",
    "d": "1001boom.com",
    "r": 0,
    "s": "1001boom",
    "sc": "Magazine",
    "t": "1001",
    "u": "http://1001boom.com/?s={{{s}}}"
  }
  ]
  """
  @leaf_key <<16>>
  @definition_separator <<1>>
  @query_placeholder <<2>>

  @type leaf_key :: <<_::8>>
  @type bang_result :: {String.t() | nil, list(String.t())}
  @type trie_node :: %{
          optional(leaf_key) => String.t(),
          optional(String.t()) => trie_node() | String.t()
        }

  @bangs_db :searex
            |> Application.app_dir("priv")
            # |> Path.join("/bang.js")
            |> Path.join("/external_bangs.json")
            |> File.read!()
            |> Jason.decode!()

  def get_db, do: @bangs_db

  @doc """
  Retrieves a node from the trie structure based on the given bang.
  Returns a tuple containing the node, the processed path, and the remaining path.
  """
  @spec get_node(trie_node(), String.t()) :: {trie_node(), String.t(), String.t()}
  def get_node(trie, bang) do
    get_node(trie["trie"], bang, "", "")
  end

  defp get_node(node, "", before, next), do: {node, before, next}

  defp get_node(node, <<letter, rest::binary>>, before, next) do
    new_next = next <> <<letter>>

    case node do
      %{^new_next => next_node} ->
        get_node(
          next_node,
          rest,
          before <> new_next,
          ""
        )

      %{} = node ->
        node
        |> Enum.find(fn {key, _} -> String.starts_with?(new_next <> rest, key) end)
        |> case do
          nil ->
            {node, before, new_next <> rest}

          {matching_key, matching_node} ->
            remaining = String.slice(new_next <> rest, String.length(matching_key)..-1//1)
            get_node(matching_node, remaining, before <> matching_key, "")
        end

      _ ->
        {node, before, new_next <> rest}
    end
  end

  @spec get_bang_definition_and_ac(map(), String.t()) :: bang_result()
  def get_bang_definition_and_ac(external_bangs_db, bang) do
    {node, before, next} = get_node(external_bangs_db, bang)

    cond do
      "" != next ->
        bang_ac_list =
          node
          |> Map.keys()
          |> Enum.filter(&String.starts_with?(&1, next))
          |> Enum.map(&(before <> &1))

        {nil, bang_ac_list}

      is_map(node) ->
        bang_definition = Map.get(node, @leaf_key)

        bang_ac_list =
          node
          |> Map.keys()
          |> Enum.reject(&(&1 == @leaf_key))
          |> Enum.map(&(before <> &1))

        {bang_definition, bang_ac_list}

      is_binary(node) ->
        {node, []}

      true ->
        {nil, []}
    end
  end

  @spec resolve_bang_definition(String.t(), String.t()) :: {String.t(), integer()}
  def resolve_bang_definition(bang_definition, query) do
    [url, rank] = String.split(bang_definition, @definition_separator)

    url =
      if String.starts_with?(url, "//") do
        "https:" <> url
      else
        url
      end

    url =
      if query == "" do
        uri = URI.parse(url)
        "#{uri.scheme}://#{uri.host}"
      else
        String.replace(url, @query_placeholder, URI.encode_www_form(query))
      end

    rank = if rank == "", do: 0, else: String.to_integer(rank)

    {url, rank}
  end

  @spec get_bang_definition_and_autocomplete(String.t(), map() | nil) :: bang_result()
  def get_bang_definition_and_autocomplete(bang, external_bangs_db \\ nil) do
    external_bangs_db = external_bangs_db || get_db()
    {bang_definition, bang_ac_list} = get_bang_definition_and_ac(external_bangs_db, bang)

    new_autocomplete =
      bang_ac_list
      |> process_autocomplete(external_bangs_db, MapSet.new(), [])
      |> Enum.sort_by(fn {bang, order} -> {-order, bang} end)
      |> Enum.map(fn {bang, _order} -> bang end)

    {bang_definition, new_autocomplete}
  end

  defp process_autocomplete([], _external_bangs_db, _done, acc), do: acc

  defp process_autocomplete([bang_ac | rest], external_bangs_db, done, acc) do
    if MapSet.member?(done, bang_ac) do
      process_autocomplete(rest, external_bangs_db, done, acc)
    else
      done = MapSet.put(done, bang_ac)

      {current_bang_definition, current_bang_ac_list} =
        get_bang_definition_and_ac(external_bangs_db, bang_ac)

      acc =
        case current_bang_definition do
          nil ->
            acc

          definition ->
            {_, order} = resolve_bang_definition(definition, "")
            [{bang_ac, order} | acc]
        end

      new_bangs =
        Enum.reject(current_bang_ac_list, fn bang ->
          MapSet.member?(done, bang) or bang in rest
        end)

      process_autocomplete(
        rest ++ new_bangs,
        external_bangs_db,
        done,
        acc
      )
    end
  end

  @doc """
  ## Examples

  iex> search_query = %{bang: "g", query: "elixir programming"}
  iex> Searex.ExternalBangs.get_bang_url(search_query)
  "https://www.google.com/search?q=elixir+programming"
  iex> search_query = %{bang: "xxx", query: "programming"}
  iex> Searex.ExternalBangs.get_bang_url(search_query)
  nil
  """
  @spec get_bang_url(map(), map() | nil) :: String.t() | nil
  def get_bang_url(search_query, external_bangs_db \\ nil) do
    external_bangs_db = external_bangs_db || get_db()

    with true <- search_query.bang != nil,
         {bang_definition, _} <-
           get_bang_definition_and_ac(external_bangs_db, search_query.bang),
         true <- is_binary(bang_definition) do
      {url, _} = resolve_bang_definition(bang_definition, search_query.query)
      url
    else
      _ -> nil
    end
  end
end
