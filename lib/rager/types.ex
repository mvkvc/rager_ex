defmodule Rager.Types do
  @moduledoc """
  Centralized type definitions for the Rager library.
  """

  @type operation :: :chat | :search | :rerank | :template

  @type options ::
          Rager.Chat.Options.t()
          | Rager.Template.Options.t()
          | Rager.Search.Options.t()
          | Rager.Rerank.Options.t()

  @type input ::
          Rager.Chat.Provider.input()
          | Rager.Template.Provider.input()
          | Rager.Search.Provider.input()
          | Rager.Rerank.Provider.input()

  @type output ::
          Rager.Chat.Provider.output()
          | Rager.Template.Provider.output()
          | Rager.Search.Provider.output()
          | Rager.Rerank.Provider.output()

  @type error ::
          Rager.Chat.Provider.error()
          | Rager.Template.Provider.error()
          | Rager.Search.Provider.error()
          | Rager.Rerank.Provider.error()

  @type provider_error ::
          {:api_error, String.t()}
          | {:auth_error, String.t()}
          | {:rate_limited, String.t()}
          | {:invalid_response, String.t()}
          | {:json_error, String.t()}
          | {:missing_credentials, String.t()}
          | {:no_results, String.t()}
          | {:missing_variable, String.t()}
          | {:invalid_syntax, String.t()}

  @type http_status :: 200..599

  @type json_object :: %{String.t() => term()}
end
