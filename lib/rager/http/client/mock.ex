defmodule Rager.Http.Client.Mock do
  @moduledoc false

  alias Rager.Http.Helper
  alias Rager.Http.Request
  alias Rager.Http.Response

  @behaviour Rager.Http.Client

  @impl true
  @spec make_request(Request.t()) :: Response.t()
  def make_request(%Request{} = request) do
    cache_file = get_cache_file(request)
    fallback_client = get_fallback_client(request)

    cache_key = generate_cache_key(request)
    cache = load_cache(cache_file)

    case Map.get(cache, cache_key) do
      nil ->
        fetch_and_cache_response(fallback_client, request, cache_file, cache_key)

      cached_response ->
        build_response_from_struct(cached_response)
    end
  end

  @spec get_cache_file(Request.t()) :: String.t()
  defp get_cache_file(request) do
    Keyword.get(request.client_options, :mock_cache_file) ||
      Application.fetch_env!(:rager, :mock_cache_file)
  end

  @spec get_fallback_client(Request.t()) :: Rager.Http.Client.adapter()
  defp get_fallback_client(request) do
    Keyword.get(request.client_options, :mock_fallback_client) ||
      Application.fetch_env!(:rager, :http_client)
  end

  @spec generate_cache_key(Request.t()) :: String.t()
  defp generate_cache_key(request) do
    clean_client_options =
      request.client_options
      |> Keyword.drop([:mock_cache_file, :mock_fallback_client])
      |> Enum.into(%{})

    clean_request = %{request | client_options: clean_client_options}
    Jason.encode!(clean_request)
  end

  @spec fetch_and_cache_response(Rager.Http.Client.adapter(), Request.t(), String.t(), String.t()) ::
          Response.t()
  defp fetch_and_cache_response(fallback_client, request, cache_file, cache_key) do
    clean_request = %{
      request
      | client_options:
          Keyword.drop(request.client_options, [:mock_cache_file, :mock_fallback_client])
    }

    response = fallback_client.make_request(clean_request)

    if response.status >= 200 and response.status < 300 do
      cache = load_cache(cache_file)

      response_map = %{
        "status" => response.status,
        "headers" => response.headers,
        "body" => response.body
      }

      updated_cache = Map.put(cache, cache_key, response_map)
      save_cache(cache_file, updated_cache)
    end

    response
  end

  @spec build_response_from_struct(map()) :: Response.t()
  defp build_response_from_struct(data) do
    %Response{
      status: data["status"],
      headers: data["headers"] || %{},
      body: data["body"]
    }
  end

  @spec load_cache(String.t()) :: map()
  defp load_cache(cache_file) do
    ensure_cache_file_exists(cache_file)

    case File.read(cache_file) do
      {:ok, content} ->
        case Helper.decode_json(content) do
          {:ok, cache} -> cache
          {:error, _} -> %{}
        end

      {:error, _} ->
        %{}
    end
  end

  @spec save_cache(String.t(), map()) :: :ok
  defp save_cache(cache_file, cache) do
    content = Jason.encode!(cache, pretty: true)
    File.write(cache_file, content)
  end

  @spec ensure_cache_file_exists(String.t()) :: :ok
  defp ensure_cache_file_exists(cache_file) do
    unless File.exists?(cache_file) do
      cache_file |> Path.dirname() |> File.mkdir_p()
      File.write(cache_file, "{}")
    end
  end
end
