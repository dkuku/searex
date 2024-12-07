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

  @doc """
  Loads the external bangs database from the priv directory.
  """
  def get_db do
    :searex
    |> Application.app_dir("priv")
    |> Path.join("/external_bangs.json")
    |> File.read!()
    |> Jason.decode!()
  end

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

    cond do
      is_map(node) && Map.has_key?(node, new_next) ->
        get_node(
          node[new_next],
          rest,
          before <> new_next,
          ""
        )

      is_map(node) ->
        # Try to find a partial match
        {matching_key, matching_node} =
          node
          |> Map.to_list()
          |> Enum.find(fn {key, _} ->
            String.starts_with?(new_next <> rest, key)
          end) || {nil, nil}

        if matching_key do
          remaining = String.slice(new_next <> rest, String.length(matching_key)..-1//1)
          get_node(matching_node, remaining, before <> matching_key, "")
        else
          {node, before, new_next <> rest}
        end

      true ->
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
      cond do
        String.starts_with?(url, "//") -> "https:" <> url
        true -> url
      end

    url =
      if query != "" do
        String.replace(url, @query_placeholder, URI.encode_www_form(query))
      else
        uri = URI.parse(url)
        "#{uri.scheme}://#{uri.host}"
      end

    rank = if rank != "", do: String.to_integer(rank), else: 0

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
