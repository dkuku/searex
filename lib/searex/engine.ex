defmodule Searex.Engine do
  @moduledoc """
  Defines the common interface and structure for search engines in Searx.
  """

  @type response :: %{
          body: any(),
          status: integer(),
          request_url: String.t()
        }

  @callback tags() :: list(String.t())
  @callback about() :: Searex.About.t()
  @callback config() :: Searex.Config.t()
  @callback request(query :: String.t(), params :: map()) :: {:ok, response()} | {:error, any()}
  @callback response(body :: any()) :: list(Searex.Result.t())
end
