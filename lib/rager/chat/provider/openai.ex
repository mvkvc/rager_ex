defmodule Rager.Chat.Provider.OpenAI do
  @moduledoc false

  @behaviour Rager.Chat.Provider

  alias Rager.Chat.{Completion, Message, Options, Schema}
  alias Rager.Http.{Request, Response}

  @impl true
  def chat(%Options{} = options, messages, client_opts, http_client) do
    headers = build_headers(options)
    request_body = build_request_body(options, messages)

    request = %Request{
      verb: :post,
      url: options.url <> "/chat/completions",
      headers: headers,
      body: Jason.encode!(request_body),
      client_options: client_opts
    }

    case http_client.make_request(request) do
      %Response{status: 200, body: body} ->
        parse_response(body, options.n)

      %Response{} = response ->
        parse_error_response(response)
    end
  end

  defp build_headers(options) do
    %{
      "Content-Type" => "application/json"
    }
    |> maybe_add_auth_header(options.api_key)
  end

  defp parse_error_response(%Response{status: status, body: body}) do
    case Jason.decode(body || "") do
      {:ok, %{"error" => %{"message" => message}}} ->
        {:error, {:api_error, message}}

      {:ok, _} ->
        {:error, {:api_error, "HTTP #{status}"}}

      {:error, _} ->
        {:error, {:json_error, "Failed to parse OpenAI error response as JSON"}}
    end
  end

  @spec maybe_add_auth_header(map(), String.t() | nil) :: map()
  defp maybe_add_auth_header(headers, nil), do: headers

  defp maybe_add_auth_header(headers, api_key) do
    Map.put(headers, "Authorization", "Bearer #{api_key}")
  end

  defp build_request_body(options, messages) do
    body = %{
      model: options.model,
      messages: format_messages(messages),
      n: options.n
    }

    body =
      if options.max_tokens, do: Map.put(body, :max_tokens, options.max_tokens), else: body

    body =
      if options.temperature, do: Map.put(body, :temperature, options.temperature), else: body

    body =
      if options.seed, do: Map.put(body, :seed, options.seed), else: body

    body =
      if options.response_format,
        do: Map.put(body, :response_format, format_response_format(options.response_format)),
        else: body

    body
  end

  defp format_messages(messages) when is_list(messages) do
    if length(messages) > 0 do
      Enum.map(messages, fn %Message{role: role, content: content} ->
        %{
          "role" => Atom.to_string(role),
          "content" => format_content(content)
        }
      end)
    else
      []
    end
  end

  defp format_messages(_) do
    []
  end

  defp format_content(content) when is_binary(content), do: content

  defp format_content(content_list) when is_list(content_list) do
    Enum.map(content_list, fn
      %{type: :text, text: text} ->
        %{"type" => "text", "text" => text}

      %{type: :image_url, image_url: url} ->
        %{"type" => "image_url", "image_url" => %{"url" => url, "detail" => "auto"}}
    end)
  end

  defp format_response_format(schema_mod) when is_atom(schema_mod) do
    %{
      "type" => "json_schema",
      "json_schema" => Schema.types_to_json_schema(schema_mod)
    }
  end

  defp format_response_format(schema_map) when is_map(schema_map) do
    schema_with_name = %{
      "name" => Map.get(schema_map, "name", "schema"),
      "schema" => schema_map
    }

    %{
      "type" => "json_schema",
      "json_schema" => schema_with_name
    }
  end

  defp parse_response(body, n) when n == 1 do
    case Jason.decode(body) do
      {:ok, %{"choices" => [choice]}} ->
        completion = parse_choice(choice)
        {:ok, completion}

      {:ok, _} ->
        {:error, {:invalid_response, "No choices in response"}}

      {:error, _} ->
        {:error, {:json_error, "Failed to parse OpenAI response as JSON"}}
    end
  end

  defp parse_response(body, n) when n > 1 do
    case Jason.decode(body) do
      {:ok, %{"choices" => choices}} ->
        completions = Enum.map(choices, &parse_choice/1)
        {:ok, completions}

      {:ok, _} ->
        {:error, {:invalid_response, "No choices in response"}}

      {:error, _} ->
        {:error, {:json_error, "Failed to parse OpenAI response as JSON"}}
    end
  end

  defp parse_choice(%{"message" => message, "finish_reason" => _finish_reason}) do
    content = Map.get(message, "content")
    tool_calls = Map.get(message, "tool_calls", [])

    tool_calls =
      Enum.map(tool_calls, fn tool_call ->
        %{
          id: Map.get(tool_call, "id"),
          type: Map.get(tool_call, "type"),
          function: Map.get(tool_call, "function", %{})
        }
      end)

    %Completion{
      content: content,
      tool_calls: tool_calls
    }
  end

  defp parse_choice(_choice) do
    %Completion{
      content: nil,
      tool_calls: []
    }
  end
end
