defmodule Rager.Template.Input do
  @moduledoc false

  @enforce_keys [:template]
  defstruct [:template, variables: %{}]

  @type t() :: %__MODULE__{
          template: String.t(),
          variables: map()
        }
end
