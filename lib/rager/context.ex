defmodule Rager.Context do
  @moduledoc false

  alias Rager.Result
  alias Rager.Template

  defstruct [:id]

  @type t() :: %__MODULE__{
          id: String.t()
        }

  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      id: Keyword.get(opts, :id, Ecto.UUID.generate())
    }
  end

  @spec template(t(), String.t(), map(), keyword()) :: {:ok, Result.t()} | {:error, Result.t()}
  def template(context, template, variables, opts \\ []) do
    options = Template.Options.new(opts)
    input = %Template.Input{template: template, variables: variables}
    execute(context, options, input, & &1.template(&2, &3))
  end

  defp execute(context, options, input, fun) do
    provider = get_provider(:template, options.provider)

    case fun.(provider, options, input) do
      {:ok, output} ->
        result =
          Result.new(
            id: context.id,
            options: options,
            input: input,
            output: output
          )

        {:ok, result}

      {:error, {_error_type, _details} = error} ->
        error_msg = "#{elem(error, 0)}: #{inspect(elem(error, 1))}"

        result =
          Result.new(
            id: context.id,
            options: options,
            input: input,
            errors: [error_msg]
          )

        {:error, result}
    end
  end

  defp get_provider(:template, :mustache), do: Template.Provider.Mustache
end
