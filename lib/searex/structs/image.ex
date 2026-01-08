defmodule Searex.Results.Image do
  @moduledoc """
  Represents an image search result.

  Compatible with Python SearXNG image result structure.
  """

  @type t :: %__MODULE__{
          name: String.t(),
          url: String.t(),
          img_src: String.t() | nil,
          thumbnail: String.t(),
          licenses: [String.t()],
          version: String.t() | nil,
          published_date: DateTime.t() | String.t() | nil,
          creators: [{String.t()} | {String.t(), String.t()}] | nil,
          keywords: [String.t()] | nil,
          engine: String.t(),
          height: integer() | nil,
          width: integer() | nil,
          nsfw: boolean() | nil,
          metadata: String.t() | nil,
          score: float(),
          positions: [integer()],
          matched_terms: [String.t()]
        }

  defstruct [
    :name,
    :url,
    :img_src,
    :thumbnail,
    :licenses,
    :keywords,
    :engine,
    :creators,
    :width,
    :height,
    :published_date,
    :nsfw,
    :version,
    :metadata,
    score: 0.0,
    positions: [],
    matched_terms: []
  ]
end
