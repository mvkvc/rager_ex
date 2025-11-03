defmodule Rager.Chat.Provider.Anthropic do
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
      url: options.url <> "/messages",
      headers: headers,
      body: Jason.encode!(request_body),
      client_options: client_opts
    }

    case http_client.make_request(request) do
      %Response{status: 200, body: body} ->
        parse_response(body)

      %Response{} = response ->
        parse_error_response(response)
    end
  end

  defp build_headers(options) do
    %{
      "content-type" => "application/json",
      "anthropic-version" => "2023-06-01"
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
        {:error, {:json_error, "Failed to parse Anthropic error response as JSON"}}
    end
  end

  @spec maybe_add_auth_header(map(), String.t() | nil) :: map()
  defp maybe_add_auth_header(headers, nil), do: headers

  defp maybe_add_auth_header(headers, api_key) do
    Map.put(headers, "x-api-key", api_key)
  end

  defp build_request_body(options, messages) do
    {system_message, user_messages} = extract_system_message(messages)

    body = %{
      model: options.model,
      messages: format_messages(user_messages),
      max_tokens: options.max_tokens || 1024
    }

    body =
      if system_message, do: Map.put(body, :system, system_message), else: body

    body =
      if options.temperature, do: Map.put(body, :temperature, options.temperature), else: body

    body =
      if options.response_format,
        do: add_structured_output_tool(body, options.response_format),
        else: body

    body
  end

  defp extract_system_message(messages) do
    case messages do
      [%Message{role: :system, content: system_content} | rest] ->
        {system_content, rest}

      _ ->
        {nil, messages}
    end
  end

  defp format_messages(messages) when is_list(messages) do
    if length(messages) > 0 do
      Enum.map(messages, fn %Message{role: role, content: content} ->
        %{
          "role" => format_role(role),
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

  defp format_role(:system), do: "user"
  defp format_role(:user), do: "user"
  defp format_role(:assistant), do: "assistant"

  defp format_content(content) when is_binary(content), do: content

  defp format_content(content_list) when is_list(content_list) do
    Enum.map(content_list, fn
      %{type: :text, text: text} ->
        %{"type" => "text", "text" => text}

      %{type: :image_url, image_url: url} ->
        if String.starts_with?(url, "data:") do
          [media_type, base64_data] = String.split(url, ";base64,", parts: 2)
          image_type = String.replace(media_type, "data:image/", "")

          %{
            "type" => "image",
            "source" => %{
              "type" => "base64",
              "media_type" => "image/#{image_type}",
              "data" => base64_data
            }
          }
        else
          %{"type" => "text", "text" => "[Image: #{url}]"}
        end
    end)
  end

  defp add_structured_output_tool(body, response_format) do
    tool_schema = convert_response_format_to_tool_schema(response_format)
    Map.put(body, :tools, [tool_schema])
  end

  defp convert_response_format_to_tool_schema(schema_mod) when is_atom(schema_mod) do
    schema = Schema.types_to_json_schema(schema_mod)

    %{
      "name" => "structured_output",
      "description" => "Generate structured output according to the provided schema",
      "input_schema" => schema["schema"]
    }
  end

  defp convert_response_format_to_tool_schema(schema_map) when is_map(schema_map) do
    %{
      "name" => "structured_output",
      "description" => "Generate structured output according to the provided schema",
      "input_schema" => schema_map
    }
  end

  defp parse_response(body) do
    case Jason.decode(body) do
      {:ok, %{"content" => content}} ->
        completion = parse_content(content)
        {:ok, completion}

      {:ok, _} ->
        {:error, {:invalid_response, "No content in response"}}

      {:error, _} ->
        {:error, {:json_error, "Failed to parse Anthropic response as JSON"}}
    end
  end

  defp parse_content(content) when is_list(content) do
    text_content =
      content
      |> Enum.filter(&(Map.get(&1, "type") == "text"))
      |> Enum.map_join("", &Map.get(&1, "text"))

    tool_calls =
      content
      |> Enum.filter(&(Map.get(&1, "type") == "tool_use"))
      |> Enum.map(&parse_tool_call/1)

    # For structured output, extract the tool call input as the main content
    final_content =
      case tool_calls do
        [%{function: %{"name" => "structured_output", "arguments" => args}} | _] ->
          args

        _ ->
          text_content
      end

    %Completion{
      content: final_content,
      tool_calls: tool_calls
    }
  end

  defp parse_content(_content) do
    %Completion{
      content: nil,
      tool_calls: []
    }
  end

  defp parse_tool_call(%{"id" => id, "name" => name, "input" => input}) do
    %{
      id: id,
      type: "function",
      function: %{
        "name" => name,
        "arguments" => Jason.encode!(input)
      }
    }
  end

  defp parse_tool_call(_), do: nil
end
