defmodule Rager.Template.Provider do
  @moduledoc false

  @type input :: Rager.Template.Input.t()

  @type output :: String.t()

  @type error ::
          {:missing_variable, String.t()}
          | {:invalid_syntax, String.t()}

  @callback template(Rager.Template.Options.t(), input()) ::
              {:ok, output()} | {:error, error()}

  @spec format_error(error()) :: String.t()
  def format_error({:missing_variable, var}), do: "Missing variable: #{var}"
  def format_error({:invalid_syntax, reason}), do: "Invalid syntax: #{reason}"
end
