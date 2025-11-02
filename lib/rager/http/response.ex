defmodule Rager.Http.Response do
  @moduledoc false

  @derive Jason.Encoder
  @enforce_keys [:status]
  defstruct [
    :status,
    headers: %{},
    body: nil
  ]

  @type t() :: %__MODULE__{
          status: integer(),
          headers: map(),
          body: String.t() | Enumerable.t() | nil
        }
end
