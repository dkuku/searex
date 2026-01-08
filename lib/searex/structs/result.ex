defmodule Searex.Result do
  @moduledoc false

  alias Searex.Scoreable

  @type t ::
          Searex.Results.SearchResult.t()
          | Searex.Results.Image.t()
          | Searex.Results.Package.t()
          | Searex.Results.Translation.t()

  @base_score 100.0
  @position_weight 2.0
  @title_match_weight 10.0
  @content_match_weight 5.0

  def calculate_score(result, query, position) do
    words = query |> String.downcase() |> String.split()

    position_score = max(0.0, @base_score - position * @position_weight)
    match_score = calculate_match_score(result, words)
    time_score = calculate_time_score(Scoreable.published(result))
    popularity_score = calculate_popularity_score(Scoreable.metadata(result))

    total_score = position_score + match_score + time_score + popularity_score
    new_positions = [position | Map.get(result, :positions, [])]

    Scoreable.update_score(result, total_score, new_positions, [])
  end

  defp calculate_match_score(result, query_words) do
    title_text = result |> Scoreable.title_text() |> String.downcase() |> String.split()
    content_text = result |> Scoreable.content_text() |> String.downcase() |> String.split()

    title_matches = count_matches(title_text, query_words) * @title_match_weight
    content_matches = count_matches(content_text, query_words) * @content_match_weight

    title_matches + content_matches
  end

  defp count_matches(text_words, query_words) do
    Enum.count(query_words, fn word ->
      Enum.any?(text_words, &String.contains?(&1, word))
    end)
  end

  defp calculate_time_score(nil), do: 0.0

  defp calculate_time_score(published) when is_binary(published) do
    case DateTime.from_iso8601(published) do
      {:ok, dt, _} -> calculate_time_score(dt)
      {:error, _} -> try_naive_datetime(published)
    end
  end

  defp calculate_time_score(%DateTime{} = published) do
    age_in_days = DateTime.diff(DateTime.utc_now(), published, :second) / 86_400
    time_score_from_age(age_in_days)
  end

  defp calculate_time_score(%NaiveDateTime{} = published) do
    now = NaiveDateTime.utc_now()
    age_in_days = NaiveDateTime.diff(now, published, :second) / 86_400
    time_score_from_age(age_in_days)
  end

  defp calculate_time_score(_), do: 0.0

  defp try_naive_datetime(published) do
    case NaiveDateTime.from_iso8601(published) do
      {:ok, dt} -> calculate_time_score(dt)
      {:error, _} -> 0.0
    end
  end

  defp time_score_from_age(age_in_days) do
    cond do
      age_in_days < 1 -> 30.0
      age_in_days < 7 -> 20.0
      age_in_days < 30 -> 10.0
      age_in_days < 365 -> 5.0
      true -> 0.0
    end
  end

  defp calculate_popularity_score(nil), do: 0.0

  defp calculate_popularity_score(metadata) do
    case Regex.scan(~r/\d+/, to_string(metadata)) do
      [] ->
        0.0

      numbers ->
        numbers
        |> List.flatten()
        |> Enum.map(&String.to_integer/1)
        |> Enum.sum()
        |> score_popularity()
    end
  end

  defp score_popularity(total) when total > 1000, do: 20.0
  defp score_popularity(total) when total > 100, do: 10.0
  defp score_popularity(total) when total > 10, do: 5.0
  defp score_popularity(_), do: 0.0
end
