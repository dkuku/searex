defprotocol Searex.Scoreable do
  @moduledoc """
  Protocol for scoring search results.

  All result types (SearchResult, Package, Image) must implement this protocol
  to enable unified scoring and ranking in search aggregation.
  """

  @doc """
  Returns the primary text field used for title matching (higher weight).
  """
  @spec title_text(t) :: String.t()
  def title_text(result)

  @doc """
  Returns the secondary text field used for content matching (lower weight).
  """
  @spec content_text(t) :: String.t()
  def content_text(result)

  @doc """
  Returns the URL for deduplication.
  """
  @spec url(t) :: String.t()
  def url(result)

  @doc """
  Returns the published datetime for time-based scoring.
  """
  @spec published(t) :: DateTime.t() | String.t() | nil
  def published(result)

  @doc """
  Returns metadata string for popularity scoring.
  """
  @spec metadata(t) :: String.t() | nil
  def metadata(result)

  @doc """
  Updates the scoring fields on the result.
  """
  @spec update_score(t, float(), list(integer()), list(String.t())) :: t
  def update_score(result, score, positions, matched_terms)
end

defimpl Searex.Scoreable, for: Searex.Results.SearchResult do
  def title_text(%{title: title}), do: title || ""
  def content_text(%{content: content}), do: content || ""
  def url(%{url: url}), do: url
  def published(%{published_date: published_date}), do: published_date
  def metadata(%{metadata: metadata}), do: metadata

  def update_score(result, score, positions, _matched_terms) do
    %{result | score: score, positions: positions}
  end
end

defimpl Searex.Scoreable, for: Searex.Results.Package do
  def title_text(%{name: name}), do: name || ""
  def content_text(%{description: description}), do: description || ""
  def url(%{url: url}), do: url
  def published(%{published_date: published_date}), do: published_date
  def metadata(%{metadata: metadata}), do: metadata

  def update_score(result, score, positions, _matched_terms) do
    %{result | score: score, positions: positions}
  end
end

defimpl Searex.Scoreable, for: Searex.Results.Image do
  def title_text(%{name: name}), do: name || ""
  # Images typically don't have description, use keywords if available
  def content_text(%{keywords: keywords}) when is_list(keywords), do: Enum.join(keywords, " ")
  def content_text(_), do: ""
  def url(%{url: url}), do: url
  def published(%{published_date: published_date}), do: published_date
  def metadata(%{metadata: metadata}), do: metadata

  def update_score(result, score, positions, _matched_terms) do
    %{result | score: score, positions: positions}
  end
end
