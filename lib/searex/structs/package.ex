defmodule Searex.Results.Package do
  @moduledoc """
  Represents a package search result (npm, hex, crates, etc).
  """

  @type t :: %__MODULE__{
          name: String.t(),
          description: String.t(),
          links: [{String.t(), String.t()}],
          url: String.t(),
          licenses: [String.t()],
          maintainers: [String.t()],
          version: String.t(),
          published_date: DateTime.t() | String.t() | nil,
          keywords: [String.t()] | nil,
          repository: String.t() | nil,
          metadata: String.t() | nil,
          engine: String.t() | nil,
          score: float(),
          positions: [integer()],
          matched_terms: [String.t()]
        }

  defstruct [
    :name,
    :description,
    :links,
    :url,
    :licenses,
    :maintainers,
    :version,
    :published_date,
    :keywords,
    :repository,
    :metadata,
    :engine,
    score: 0.0,
    positions: [],
    matched_terms: []
  ]
end
