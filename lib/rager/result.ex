defmodule Rager.Result do
  @moduledoc false

  alias Rager.Types

  defstruct [
    :id,
    :operation,
    :options,
    :input,
    :output,
    :errors
  ]

  @type t() :: %__MODULE__{
          id: String.t(),
          operation: Types.operation(),
          options: Types.options(),
          input: Types.input(),
          output: Types.output() | nil,
          errors: [String.t()]
        }

  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      id: Keyword.get(opts, :id, Ecto.UUID.generate()),
      operation: Keyword.fetch!(opts, :operation),
      options: Keyword.fetch!(opts, :options),
      input: Keyword.fetch!(opts, :input),
      output: Keyword.get(opts, :output),
      errors: Keyword.get(opts, :errors, [])
    }
  end
end
