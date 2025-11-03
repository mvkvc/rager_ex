defmodule Rager.Rerank.Provider do
  @moduledoc false

  alias Rager.Http

  @type input() :: Rager.Rerank.Input.t()

  @type output() :: Rager.Rerank.Result.t()

  @type error() ::
          {:missing_credentials, String.t()} | Http.Helper.error()

  @callback rerank(Rager.Rerank.Options.t(), input(), keyword(), Rager.Http.Client.adapter()) ::
              {:ok, output()} | {:error, error()}

  @spec format_error(error()) :: String.t()
  def format_error({:missing_credentials, message}), do: message
  def format_error(error), do: Http.Helper.format_error(error)
end
