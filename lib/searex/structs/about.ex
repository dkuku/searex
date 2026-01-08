defmodule Searex.About do
  @moduledoc """
  Metadata about a search engine.

  ## Status

  The `status` field indicates the engine's operational state:
  - `:working` - Engine is fully functional
  - `:broken` - Engine has known issues (API changes, auth required, etc.)
  - `:beta` - Engine is experimental/under development

  ## Skip Reason

  The `skip_reason` field provides context when `status` is not `:working`.
  This helps agents understand what needs to be fixed.
  """

  @type status :: :working | :broken | :beta

  @type t :: %__MODULE__{
          website: String.t() | nil,
          wikidata_id: String.t() | nil,
          official_api_documentation: String.t() | nil,
          use_official_api: boolean(),
          require_api_key: boolean(),
          results: String.t(),
          status: status(),
          skip_reason: String.t() | nil
        }

  defstruct [
    :website,
    :wikidata_id,
    :official_api_documentation,
    :results,
    :skip_reason,
    use_official_api: false,
    require_api_key: false,
    status: :working
  ]
end
