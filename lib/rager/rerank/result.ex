defmodule Rager.Rerank.Result do
  @moduledoc false

  @enforce_keys [:indices, :documents, :scores]
  defstruct [:indices, :documents, :scores]

  @type t() :: %__MODULE__{
          indices: [non_neg_integer()],
          documents: [String.t()],
          scores: [float()]
        }
end
