defmodule Rager.Chat.Provider do
  @moduledoc false

  alias Rager.Http.Helper

  @type input() :: [Rager.Chat.Message.t()]

  @type output() :: String.t() | [String.t()] | map() | [map()]

  @type error() ::
          {:missing_credentials, String.t()} | Helper.error()

  @callback chat(Rager.Chat.Options.t(), input(), keyword(), Rager.Http.Client.adapter()) ::
              {:ok, output()} | {:error, error()}

  @spec format_error(error()) :: String.t()
  def format_error({:missing_credentials, message}), do: message
  def format_error(error), do: Helper.format_error(error)
end
