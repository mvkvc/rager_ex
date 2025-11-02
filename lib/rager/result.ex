defmodule Rager.Result do
  @moduledoc false

  defstruct [
    :id,
    :options,
    :input,
    :output,
    errors: []
  ]

  @type t() :: %__MODULE__{
          id: String.t(),
          options: Rager.options(),
          input: Rager.input(),
          output: Rager.output(),
          errors: [String.t()]
        }

  @spec new(keyword()) :: t() | :error
  def new(opts \\ []) do
    with {:ok, options} <- Keyword.fetch(opts, :options),
         {:ok, input} <- Keyword.fetch(opts, :input) do
      output = Keyword.get(opts, :output)
      errors = Keyword.get(opts, :errors, [])

      %__MODULE__{
        id: Keyword.get(opts, :id, Ecto.UUID.generate()),
        options: options,
        input: input,
        output: output,
        errors: errors
      }
    end
  end
end
