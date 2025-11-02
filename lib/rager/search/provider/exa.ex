defmodule Rager.Search.Provider.Exa do
  @moduledoc false

  alias Rager.Http
  alias Rager.Search

  @behaviour Search.Provider

  @impl true
  @spec search(Search.Options.t(), String.t(), keyword(), Rager.Http.Client.adapter()) ::
          {:ok, Search.Provider.output()} | {:error, Search.Provider.error()}
  def search(options, query, client_opts, http_client) do
    case get_api_key(options) do
      nil ->
        {:error,
         {:missing_credentials,
          "Exa API key not found. Provide via :api_key option or EXA_API_KEY environment variable."}}

      api_key ->
        url = "https://api.exa.ai/search"

        body =
          %{
            "query" => query,
            "numResults" => options.n,
            "type" => "auto",
            "contents" => %{"text" => true}
          }
          |> Map.merge(options.provider_opts)

        headers = %{
          "Content-Type" => "application/json",
          "x-api-key" => api_key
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
          extract_results(decoded, query)
        end
    end
  end

  @spec extract_results(map(), String.t()) ::
          {:ok, Search.Provider.output()} | {:error, Search.Provider.error()}
  defp extract_results(%{"results" => results}, query) when is_list(results) do
    mapped_results =
      results
      |> Enum.map(&map_exa_result/1)
      |> Enum.reject(&is_nil/1)

    if length(mapped_results) > 0 do
      {:ok, mapped_results}
    else
      {:error, {:no_results, query}}
    end
  end

  defp extract_results(_decoded, _query) do
    {:error, {:api_error, "Invalid response format"}}
  end

  @spec map_exa_result(map()) :: Search.Result.t() | nil
  defp map_exa_result(%{"url" => url, "title" => title, "text" => content}) do
    %Search.Result{
      url: url,
      title: title,
      content: content
    }
  end

  defp map_exa_result(_), do: nil

  @spec get_api_key(Search.Options.t()) :: String.t() | nil
  defp get_api_key(options) do
    options.api_key || System.get_env("EXA_API_KEY")
  end
end
