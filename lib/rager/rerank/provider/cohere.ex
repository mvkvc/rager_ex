defmodule Rager.Rerank.Provider.Cohere do
  @moduledoc false

  alias Rager.Http
  alias Rager.Rerank

  @behaviour Rerank.Provider

  @impl true
  @spec rerank(Rerank.Options.t(), Rerank.Input.t(), keyword(), Rager.Http.Client.adapter()) ::
          {:ok, Rerank.Provider.output()} | {:error, Rerank.Provider.error()}
  def rerank(options, input, client_opts, http_client) do
    case get_api_key(options) do
      nil ->
        {:error,
         {:missing_credentials,
          "Cohere API key not found. Provide via :api_key option or COHERE_API_KEY environment variable."}}

      api_key ->
        url = options.url

        body =
          %{
            "model" => "rerank-v3.5",
            "query" => input.query,
            "documents" => input.documents,
            "top_n" => options.top_k || length(input.documents),
            "return_documents" => options.return_documents
          }
          |> Map.merge(options.provider_opts)

        headers = %{
          "Content-Type" => "application/json",
          "Authorization" => "Bearer #{api_key}"
        }

        request = %Http.Request{
          url: url,
          verb: :post,
          headers: headers,
          body: Jason.encode!(body),
          client_options: client_opts
        }

        response = http_client.make_request(request)

        with {:ok, response} <- Http.Helper.handle_http_request(response),
             {:ok, decoded} <- Http.Helper.decode_json(response.body) do
          extract_results(decoded)
        end
    end
  end

  @spec extract_results(map()) ::
          {:ok, Rerank.Provider.output()} | {:error, Rerank.Provider.error()}
  defp extract_results(%{"results" => results}) when is_list(results) do
    indices = Enum.map(results, & &1["index"])
    scores = Enum.map(results, & &1["relevance_score"])

    # Note: Cohere returns documents as maps with "text" key when return_documents: true
    documents =
      case results |> List.first() |> Map.get("document") do
        nil -> []
        _ -> Enum.map(results, fn result -> result["document"]["text"] end)
      end

    result = %Rerank.Result{
      indices: indices,
      documents: documents,
      scores: scores
    }

    {:ok, result}
  end

  defp extract_results(_decoded) do
    {:error, {:api_error, "Invalid response format from Cohere API"}}
  end

  @spec get_api_key(Rerank.Options.t()) :: String.t() | nil
  defp get_api_key(options) do
    options.api_key || System.get_env("COHERE_API_KEY")
  end
end
