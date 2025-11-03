defmodule Rager.Context do
  @moduledoc false

  alias Rager.Chat
  alias Rager.Http.Helper
  alias Rager.Rerank
  alias Rager.Result
  alias Rager.Search
  alias Rager.Template
  alias Rager.Types

  defstruct [:id, :client_opts, :http_client, :retries, :retry_ms]

  @type t() :: %__MODULE__{
          id: String.t(),
          client_opts: keyword(),
          http_client: module(),
          retries: non_neg_integer(),
          retry_ms: non_neg_integer()
        }

  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      id: Keyword.get(opts, :id, Ecto.UUID.generate()),
      client_opts: Keyword.get(opts, :client_opts, []),
      http_client: Keyword.get(opts, :http_client, Helper.default_http_client()),
      retries: Keyword.get(opts, :retries, 0),
      retry_ms: Keyword.get(opts, :retry_ms, 1000)
    }
  end

  @spec chat(t(), [Chat.Message.t()], keyword()) ::
          {:ok, Result.t()} | {:error, Chat.Provider.error() | Ecto.Changeset.t()}
  def chat(context, messages, opts \\ []) do
    with {:ok, options} <- Chat.Options.new(opts) do
      execute(
        context,
        :chat,
        options,
        messages,
        & &1.chat(&2, &3, context.client_opts, context.http_client)
      )
    end
  end

  @spec search(t(), String.t(), keyword()) ::
          {:ok, Result.t()} | {:error, Rager.Search.Provider.error() | Ecto.Changeset.t()}
  def search(context, query, opts \\ []) do
    with {:ok, options} <- Search.Options.new(opts) do
      execute(
        context,
        :search,
        options,
        query,
        & &1.search(&2, &3, context.client_opts, context.http_client)
      )
    end
  end

  @spec rerank(t(), String.t(), [String.t()], keyword()) ::
          {:ok, Result.t()} | {:error, Rager.Rerank.Provider.error() | Ecto.Changeset.t()}
  def rerank(context, query, documents, opts \\ []) do
    with {:ok, options} <- Rerank.Options.new(opts) do
      input = %Rerank.Input{query: query, documents: documents}

      execute(
        context,
        :rerank,
        options,
        input,
        & &1.rerank(&2, &3, context.client_opts, context.http_client)
      )
    end
  end

  @spec template(t(), String.t(), map(), keyword()) ::
          {:ok, Result.t()} | {:error, Rager.Template.Provider.error() | Ecto.Changeset.t()}
  def template(context, template, variables, opts \\ []) do
    with {:ok, options} <- Template.Options.new(opts) do
      input = %Template.Input{template: template, variables: variables}
      execute(context, :template, options, input, & &1.template(&2, &3))
    end
  end

  @spec execute(t(), Types.operation(), Types.options(), Types.input(), function()) ::
          {:ok, Result.t()} | {:error, term()}
  defp execute(context, operation, options, input, fun) do
    provider = get_provider(operation, options.provider)
    execute_with_retry(context, operation, options, input, fun, provider, 0, [])
  end

  @spec execute_with_retry(
          t(),
          Types.operation(),
          Types.options(),
          Types.input(),
          function(),
          module(),
          non_neg_integer(),
          [String.t()]
        ) :: {:ok, Result.t()} | {:error, term()}
  defp execute_with_retry(context, operation, options, input, fun, provider, retry, errors) do
    case fun.(provider, options, input) do
      {:ok, output} ->
        result =
          Result.new(
            id: context.id,
            operation: operation,
            options: options,
            input: input,
            output: output
          )

        {:ok, result}

      {:error, error} ->
        format_error_fun = get_format_error(operation)
        formatted_error = format_error_fun.(error)
        accumulated_errors = errors ++ [formatted_error]

        if retry < context.retries and retryable_error?(error) do
          Process.sleep(context.retry_ms)

          execute_with_retry(
            context,
            operation,
            options,
            input,
            fun,
            provider,
            retry + 1,
            accumulated_errors
          )
        else
          result =
            Result.new(
              id: context.id,
              operation: operation,
              options: options,
              input: input,
              errors: accumulated_errors
            )

          {:error, {error, result}}
        end
    end
  end

  @spec get_provider(Types.operation(), String.t()) :: module()
  defp get_provider(:chat, "openai"), do: Chat.Provider.OpenAI
  defp get_provider(:chat, "anthropic"), do: Chat.Provider.Anthropic
  defp get_provider(:template, "mustache"), do: Template.Provider.Mustache
  defp get_provider(:search, "exa"), do: Search.Provider.Exa
  defp get_provider(:rerank, "cohere"), do: Rerank.Provider.Cohere

  @spec get_format_error(Types.operation()) :: (term() -> String.t())
  defp get_format_error(:chat), do: &Chat.Provider.format_error/1
  defp get_format_error(:template), do: &Template.Provider.format_error/1
  defp get_format_error(:search), do: &Search.Provider.format_error/1
  defp get_format_error(:rerank), do: &Rerank.Provider.format_error/1

  @spec retryable_error?(term()) :: boolean()
  defp retryable_error?({:rate_limited, _reason}), do: true
  defp retryable_error?({:api_error, _reason}), do: true
  defp retryable_error?({:auth_error, _reason}), do: false
  defp retryable_error?({:missing_credentials, _reason}), do: false
  defp retryable_error?({:json_error, _reason}), do: false
  defp retryable_error?({:invalid_response, _reason}), do: false
  defp retryable_error?(_), do: false
end
