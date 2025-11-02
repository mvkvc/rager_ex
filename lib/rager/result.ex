defmodule Rager.Result do
  @moduledoc false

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
          operation: Rager.operation(),
          options: Rager.options(),
          input: Rager.input(),
          output: Rager.output() | nil,
          errors: [String.t()]
        }

  @spec new(keyword()) :: t() | :error
  def new(opts \\ []) do
    with {:ok, operation} <- Keyword.fetch(opts, :operation),
         {:ok, options} <- Keyword.fetch(opts, :options),
         {:ok, input} <- Keyword.fetch(opts, :input) do
      %__MODULE__{
        id: Keyword.get(opts, :id, Ecto.UUID.generate()),
        operation: operation,
        options: options,
        input: input,
        output: Keyword.get(opts, :output),
        errors: Keyword.get(opts, :errors, [])
      }
    end
  end
end
