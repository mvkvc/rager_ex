defmodule RagerTestHarness.Http do
  @moduledoc false

  import ExUnit.Assertions
  alias Rager.Http.Helper
  alias Rager.Http.Request
  alias Rager.Http.Response

  defmacro __using__(opts) do
    # credo:disable-for-next-line Credo.Check.Refactor.LongQuoteBlocks
    quote do
      use ExUnit.Case, async: false

      @adapter unquote(Keyword.get(opts, :adapter, Rager.Http.Client.Mock))
      @client_options unquote(Keyword.get(opts, :client_options, []))

      setup do
        {:ok, %{adapter: @adapter, client_options: @client_options}}
      end

      defp build_request(base_request, context) do
        %{base_request | client_options: base_request.client_options ++ context.client_options}
      end

      defp httpbin_base do
        case System.get_env("HTTPBIN_URL") do
          nil -> "http://localhost:80"
          url -> String.trim_trailing(url, "/")
        end
      end

      defp assert_valid_json(body, message \\ "Should be valid JSON") do
        case Jason.decode(body) do
          {:ok, _} -> assert true, message
          {:error, _} -> flunk("#{message}: Invalid JSON - #{inspect(body)}")
        end
      end

      defp assert_json_error(body, message \\ "Should be JSON error") do
        case Helper.decode_json(body) do
          {:ok, _} -> flunk("#{message}: Expected JSON error but got valid JSON")
          {:error, {:json_error, _}} -> assert true, message
          {:error, _} -> flunk("#{message}: Expected JSON error but got different error")
        end
      end

      describe "HTTP GET requests" do
        test "simple get request", context do
          request =
            %Request{
              url: "#{httpbin_base()}/get",
              verb: :get,
              headers: %{"User-Agent" => "rager-test"}
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert %Response{} = response
          assert response.status == 200
          assert is_binary(response.body)
          assert is_map(response.headers)

          assert_valid_json(response.body)
          body_json = Jason.decode!(response.body)
          assert body_json["headers"]["User-Agent"] == "rager-test"
        end

        test "get request with query parameters", context do
          request =
            %Request{
              url: "#{httpbin_base()}/get?param1=value1&param2=value2",
              verb: :get
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["args"]["param1"] == "value1"
          assert body_json["args"]["param2"] == "value2"
        end

        test "get request with custom headers", context do
          request =
            %Request{
              url: "#{httpbin_base()}/headers",
              verb: :get,
              headers: %{
                "X-Custom-Header" => "custom-value",
                "Authorization" => "Bearer token123"
              }
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["headers"]["X-Custom-Header"] == "custom-value"
          assert body_json["headers"]["Authorization"] == "Bearer token123"
        end
      end

      describe "HTTP POST requests" do
        test "post JSON data", context do
          json_body = ~s({"name": "test", "value": 123})

          request =
            %Request{
              url: "#{httpbin_base()}/post",
              verb: :post,
              headers: %{"Content-Type" => "application/json"},
              body: json_body
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["json"]["name"] == "test"
          assert body_json["json"]["value"] == 123
          assert body_json["headers"]["Content-Type"] == "application/json"
        end

        test "post form data", context do
          form_body = "name=test&value=123"

          request =
            %Request{
              url: "#{httpbin_base()}/post",
              verb: :post,
              headers: %{"Content-Type" => "application/x-www-form-urlencoded"},
              body: form_body
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["form"]["name"] == "test"
          assert body_json["form"]["value"] == "123"
        end

        test "post raw text", context do
          text_body = "Hello, World!"

          request =
            %Request{
              url: "#{httpbin_base()}/post",
              verb: :post,
              headers: %{"Content-Type" => "text/plain"},
              body: text_body
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["data"] == text_body
        end
      end

      describe "HTTP PUT requests" do
        test "put JSON data", context do
          json_body = ~s({"updated": true})

          request =
            %Request{
              url: "#{httpbin_base()}/put",
              verb: :put,
              headers: %{"Content-Type" => "application/json"},
              body: json_body
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["json"]["updated"] == true
        end
      end

      describe "HTTP DELETE requests" do
        test "delete request", context do
          request =
            %Request{
              url: "#{httpbin_base()}/delete",
              verb: :delete
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert Map.has_key?(body_json, "url")
        end
      end

      describe "HTTP PATCH requests" do
        test "patch JSON data", context do
          json_body = ~s({"patched": true})

          request =
            %Request{
              url: "#{httpbin_base()}/patch",
              verb: :patch,
              headers: %{"Content-Type" => "application/json"},
              body: json_body
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
          body_json = Jason.decode!(response.body)
          assert body_json["json"]["patched"] == true
        end
      end

      describe "Response handling" do
        test "404 not found", context do
          request =
            %Request{
              url: "#{httpbin_base()}/status/404",
              verb: :get
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 404
        end

        test "500 server error", context do
          request =
            %Request{
              url: "#{httpbin_base()}/status/500",
              verb: :get,
              client_options: [max_retries: 0]
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 500
        end

        test "response with delay", context do
          request =
            %Request{
              url: "#{httpbin_base()}/delay/1",
              verb: :get,
              timeout: 2000
            }
            |> build_request(context)

          response = context.adapter.make_request(request)

          assert response.status == 200
        end
      end

      describe "JSON error handling" do
        test "Http.Helper.decode_json handles malformed JSON", _context do
          malformed_json = ~s({"invalid": json})
          assert_json_error(malformed_json, "Malformed JSON should return json_error")

          valid_json = ~s({"valid": "json"})
          assert_valid_json(valid_json, "Valid JSON should parse successfully")
        end
      end
    end
  end
end
