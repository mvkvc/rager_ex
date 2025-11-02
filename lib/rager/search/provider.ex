defmodule Rager.Search.Provider do
  @moduledoc false

  alias Rager.Http

  @type input() :: String.t()

  @type output() :: [Rager.Search.Result.t()]

  @type error() ::
          {:no_results, String.t()} | {:missing_credentials, String.t()} | Http.Helper.error()

  @callback search(Rager.Search.Options.t(), input(), keyword(), Rager.Http.Client.adapter()) ::
              {:ok, output()} | {:error, error()}

  @spec format_error(error()) :: String.t()
  def format_error({:no_results, query}), do: "No results found for query: #{query}"
  def format_error({:missing_credentials, message}), do: message
  def format_error(error), do: Http.Helper.format_error(error)
end
