defmodule Rager.Http.Helper do
  @moduledoc false

  alias Rager.Http.Response

  @spec default_http_client() :: Rager.Http.Client.adapter()
  def default_http_client, do: Rager.Http.Client.Req

  @type error() ::
          {:api_error, String.t()}
          | {:auth_error, String.t()}
          | {:rate_limited, String.t()}
          | {:json_error, String.t()}

  @spec format_error(error()) :: String.t()
  def format_error({:api_error, reason}), do: "API error: #{reason}"
  def format_error({:auth_error, reason}), do: "Authentication error: #{reason}"
  def format_error({:rate_limited, reason}), do: "Rate limited: #{reason}"
  def format_error({:json_error, reason}), do: "JSON parsing error: #{reason}"

  @spec decode_json(String.t()) :: {:ok, map()} | {:error, error()}
  def decode_json(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, data} ->
        {:ok, data}

      {:error, %Jason.DecodeError{} = error} ->
        {:error, {:json_error, "Failed to decode JSON response: #{Exception.message(error)}"}}
    end
  end

  @spec handle_http_request(Response.t()) :: {:ok, Response.t()} | {:error, error()}
  def handle_http_request(response) do
    case response do
      %{status: 401} ->
        {:error, {:auth_error, "Invalid API key"}}

      %{status: 429} ->
        {:error, {:rate_limited, "Rate limit exceeded"}}

      %{status: status} when status >= 400 ->
        {:error, {:api_error, "HTTP #{status}"}}

      %{status: _status} = resp ->
        {:ok, resp}
    end
  end
end
