defmodule Rager.Rerank.Input do
  @moduledoc false

  @enforce_keys [:query, :documents]
  defstruct [:query, :documents]

  @type t() :: %__MODULE__{
          query: String.t(),
          documents: [String.t()]
        }
end
