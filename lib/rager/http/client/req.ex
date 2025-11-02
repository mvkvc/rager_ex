defmodule Rager.Http.Client.Req do
  @moduledoc false

  alias Rager.Http.Request
  alias Rager.Http.Response

  @behaviour Rager.Http.Client

  @impl true
  def make_request(%Request{} = request) do
    options = build_req_options(request)

    case Req.request([method: request.verb, url: request.url] ++ options ++ request.options) do
      {:ok, %{status: status, headers: headers, body: body}} ->
        %Response{
          status: status,
          headers: Enum.into(headers, %{}),
          body: body
        }

      {:error, reason} ->
        %Response{
          status: 500,
          headers: %{},
          body: "Request failed: #{inspect(reason)}"
        }
    end
  end

  defp build_req_options(%Request{} = request) do
    []
    |> maybe_add_headers(request.headers)
    |> maybe_add_body(request.body)
    |> maybe_add_timeout(request.timeout)
    |> maybe_add_stream(request.stream)
  end

  defp maybe_add_headers(options, headers) when is_map(headers) and map_size(headers) > 0 do
    Keyword.put(options, :headers, Enum.to_list(headers))
  end

  defp maybe_add_headers(options, _), do: options

  defp maybe_add_body(options, nil), do: options

  defp maybe_add_body(options, body) do
    Keyword.put(options, :body, body)
  end

  defp maybe_add_timeout(options, nil), do: options

  defp maybe_add_timeout(options, timeout) do
    Keyword.put(options, :receive_timeout, timeout)
  end

  defp maybe_add_stream(options, true), do: Keyword.put(options, :into, :self)
  defp maybe_add_stream(options, _), do: options
end
