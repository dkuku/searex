defmodule Searex.Config do
  @moduledoc false
  @type t :: %__MODULE__{
          paging: boolean(),
          time_range_support: boolean(),
          categories: list(String.t()),
          results_per_page: integer() | nil,
          max_page: integer() | nil,
          safesearch: boolean() | nil,
          language_support: boolean() | nil
        }
  defstruct [
    :paging,
    :time_range_support,
    :categories,
    :language_support,
    :safesearch,
    :results_per_page,
    :max_page
  ]
end
