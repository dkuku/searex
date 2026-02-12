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

defmodule Searex.Engine.Custom do
  @moduledoc """
  Behaviour for custom engine modules that only implement request/response logic.

  Custom engines get their metadata (tags, about, config) from YAML configuration
  in `priv/engines.yml`. They only need to implement `request/2` and `response/1`.

  ## Example

      defmodule Searex.Engines.HackerNews do
        @behaviour Searex.Engine.Custom

        @impl true
        def request(query, params) do
          # Build and execute the HTTP request
          Req.get(url: build_url(query, params))
        end

        @impl true
        def response(%{"hits" => hits}) do
          Enum.map(hits, &format_result/1)
        end
      end
  """

  @type response :: %{
          body: any(),
          status: integer(),
          request_url: String.t()
        }

  @callback request(query :: String.t(), params :: map()) :: {:ok, response()} | {:error, any()}
  @callback response(body :: any()) :: list()
end
