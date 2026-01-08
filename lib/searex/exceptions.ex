defmodule Searex.CaptchaException do
  @moduledoc false
  defexception message: "CAPTCHA was detected"
end

defmodule Searex.RateLimitException do
  @moduledoc false
  defexception message: "Rate limit exceeded"
end

defmodule Searex.ParseException do
  @moduledoc false
  defexception [:message]

  def exception(value) do
    msg = "Failed to parse search results: #{inspect(value)}"
    %__MODULE__{message: msg}
  end
end
