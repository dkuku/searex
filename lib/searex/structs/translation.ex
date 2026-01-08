defmodule Searex.Results.Translation do
  @moduledoc """
  Represents a translation result from translation engines like DeepL or LibreTranslate.

  Compatible with Python SearXNG Translations structure.
  """

  @type item :: %{
          text: String.t(),
          transliteration: String.t(),
          examples: [String.t()],
          definitions: [String.t()],
          synonyms: [String.t()]
        }

  @type t :: %__MODULE__{
          translations: [item()],
          url: String.t() | nil,
          engine: String.t(),
          score: float(),
          positions: [integer()],
          matched_terms: [String.t()]
        }

  defstruct [
    :url,
    :engine,
    translations: [],
    score: 0.0,
    positions: [],
    matched_terms: []
  ]

  @doc """
  Creates a simple translation item.
  """
  def item(text, opts \\ []) do
    %{
      text: text,
      transliteration: Keyword.get(opts, :transliteration, ""),
      examples: Keyword.get(opts, :examples, []),
      definitions: Keyword.get(opts, :definitions, []),
      synonyms: Keyword.get(opts, :synonyms, [])
    }
  end
end
