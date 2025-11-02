defmodule Rager.Template.Provider do
  @moduledoc false

  @type input :: Rager.Template.Input.t()

  @type output :: String.t()

  @type error ::
          {:missing_variable, String.t()}
          | {:invalid_syntax, String.t()}

  @callback template(Rager.Template.Options.t(), input()) ::
              {:ok, output()} | {:error, error()}
end
