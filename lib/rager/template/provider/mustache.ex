defmodule Rager.Template.Provider.Mustache do
  @moduledoc false

  @behaviour Rager.Template.Provider

  @impl true
  @spec template(Rager.Template.Options.t(), Rager.Template.Provider.input()) ::
          {:ok, Rager.Template.Provider.output()} | {:error, Rager.Template.Provider.error()}
  def template(options, input) do
    render_opts = [
      key_type: :binary
    ]

    render_opts =
      if options.strict do
        [:raise_on_context_miss | render_opts]
      else
        render_opts
      end

    result = :bbmustache.render(input.template, input.variables, render_opts)
    {:ok, result}
  rescue
    error in [ErlangError] ->
      case error do
        %ErlangError{original: {:context_missing, {:key, var_name}}} ->
          {:error, {:missing_variable, var_name}}

        %ErlangError{original: {:incorrect_format, format_error}} ->
          {:error, {:invalid_syntax, "Invalid template format: #{inspect(format_error)}"}}
      end
  end
end
