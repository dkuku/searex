defmodule Searex.Results.SearchResult do
  @moduledoc """
  Represents a search result across different engines.

  Compatible with Python SearXNG MainResult structure.
  """

  @type t :: %__MODULE__{
          url: String.t() | nil,
          title: String.t(),
          content: String.t(),
          img_src: String.t() | nil,
          thumbnail: String.t() | nil,
          published_date: DateTime.t() | nil,
          length: integer() | nil,
          views: String.t() | nil,
          author: String.t() | nil,
          metadata: String.t() | nil,
          engine: String.t(),
          engines: MapSet.t(String.t()),
          category: String.t() | nil,
          suggestion: String.t() | nil,
          answer: String.t() | nil,
          score: float(),
          positions: [integer()],
          matched_terms: [String.t()],
          priority: String.t()
        }

  defstruct [
    :url,
    :title,
    :content,
    :img_src,
    :thumbnail,
    :published_date,
    :length,
    :views,
    :author,
    :metadata,
    :engine,
    :category,
    :suggestion,
    :answer,
    engines: MapSet.new(),
    score: 0.0,
    positions: [],
    matched_terms: [],
    priority: ""
  ]
end
