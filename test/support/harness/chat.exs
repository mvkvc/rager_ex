defmodule ChatTestHarness do
  alias Rager.Chat.{Completion, Message, Options, Schema}
  alias Rager.Context
  alias Rager.Result

  import ExUnit.Assertions

  defmacro __using__(opts) do
    quote do
      use ExUnit.Case, async: true

      @provider unquote(Keyword.get(opts, :provider))
      @client_options unquote(Keyword.get(opts, :client_options, []))
      @provider_options unquote(Keyword.get(opts, :provider_options, []))

      setup do
        ChatTestHarness.setup_chat_harness(
          @provider,
          @client_options,
          @provider_options
        )
      end

      test "can perform a simple chat completion", state do
        ChatTestHarness.test_simple_chat(state)
      end

      test "can perform chat with multiple completions", state do
        ChatTestHarness.test_multiple_completions_or_validation_error(state)
      end

      test "can handle image content", state do
        ChatTestHarness.test_image_content(state)
      end

      test "can handle structured output with schema module", state do
        ChatTestHarness.test_structured_output_schema(state)
      end

      test "can handle structured output with json schema", state do
        ChatTestHarness.test_structured_output_json(state)
      end

      test "validates options correctly", state do
        ChatTestHarness.test_options_validation(state)
      end

      test "validates schema correctly", state do
        ChatTestHarness.test_schema_validation(state)
      end
    end
  end

  def setup_chat_harness(provider, client_options, provider_options) do
    context = Context.new(http_client: Rager.Http.Client.Mock, client_opts: client_options)

    {:ok,
     %{
       context: context,
       provider: provider,
       client_options: client_options,
       provider_options: provider_options
     }}
  end

  def test_conversations do
    %{
      simple: [
        %Message{role: :system, content: "You are a helpful assistant."},
        %Message{role: :user, content: "What is 2 + 2?"}
      ],
      multiple: [
        %Message{role: :system, content: "You are a creative assistant."},
        %Message{role: :user, content: "Give me three names for a cat."}
      ],
      image: [
        %Message{role: :system, content: "You are a helpful assistant."},
        %Message{
          role: :user,
          content: [
            %{type: :text, text: "What do you see in this image?"},
            %{
              type: :image_url,
              image_url:
                "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg=="
            }
          ]
        }
      ]
    }
  end

  def get_conversation(_provider, test_name) do
    test_conversations()[test_name]
  end

  def test_simple_chat(state) do
    messages = get_conversation(state.provider, :simple)
    options = [provider: state.provider] ++ state.provider_options

    result = Context.chat(state.context, messages, options)

    assert {:ok, result = %Result{}} = result
    assert is_struct(result.output, Completion)
    assert is_binary(result.output.content)
    assert result.output.tool_calls == []
    assert result.errors == []
  end

  def test_multiple_completions(state) do
    messages = get_conversation(state.provider, :multiple)
    options = [provider: state.provider, n: 3] ++ state.provider_options

    {:ok, result = %Result{}} = Context.chat(state.context, messages, options)

    assert is_list(result.output)
    assert length(result.output) == 3
    assert result.errors == []

    Enum.each(result.output, fn completion ->
      assert %Completion{} = completion
      assert is_binary(completion.content)
      assert completion.tool_calls == []
    end)
  end

  def test_multiple_completions_or_validation_error(state) do
    messages = get_conversation(state.provider, :multiple)
    options = [provider: state.provider, n: 3] ++ state.provider_options

    case Context.chat(state.context, messages, options) do
      {:ok, result = %Result{}} ->
        assert is_list(result.output)
        assert length(result.output) == 3
        assert result.errors == []

        Enum.each(result.output, fn completion ->
          assert %Completion{} = completion
          assert is_binary(completion.content)
          assert completion.tool_calls == []
        end)

      {:error, changeset} when is_struct(changeset, Ecto.Changeset) ->
        assert changeset.errors[:n] != nil
        {error_message, _} = changeset.errors[:n]
        assert String.contains?(error_message, "multiple completions")
    end
  end

  def test_image_content(state) do
    messages = get_conversation(state.provider, :image)
    options = [provider: state.provider] ++ state.provider_options

    {:ok, result = %Result{}} = Context.chat(state.context, messages, options)

    assert is_struct(result.output, Completion)
    assert is_binary(result.output.content)
    assert result.errors == []
  end

  def test_structured_output_schema(state) do
    messages = [
      %Message{
        role: :system,
        content: "You are a helpful assistant that responds with structured data."
      },
      %Message{role: :user, content: "Create a user profile for John Doe"}
    ]

    options =
      [
        provider: state.provider,
        response_format: TestChatSchema
      ] ++ state.provider_options

    {:ok, result = %Result{}} = Context.chat(state.context, messages, options)

    assert is_struct(result.output, Completion)
    assert result.output.content != nil
    assert result.errors == []

    case Jason.decode(result.output.content) do
      {:ok, structured_data} ->
        {:ok, _validated} = Schema.validate_output(TestChatSchema, structured_data)

      {:error, _} ->
        flunk("Expected valid JSON response")
    end
  end

  def test_structured_output_json(state) do
    messages = [
      %Message{
        role: :system,
        content: "You are a helpful assistant that responds with structured data."
      },
      %Message{role: :user, content: "Create a simple item"}
    ]

    json_schema = %{
      "type" => "object",
      "properties" => %{
        "name" => %{"type" => "string"},
        "value" => %{"type" => "integer"}
      },
      "required" => ["name"]
    }

    options =
      [
        provider: state.provider,
        response_format: json_schema
      ] ++ state.provider_options

    {:ok, result = %Result{}} = Context.chat(state.context, messages, options)

    assert is_struct(result.output, Completion)
    assert result.output.content != nil
    assert result.errors == []

    case Jason.decode(result.output.content) do
      {:ok, _structured_data} ->
        :ok

      {:error, _} ->
        flunk("Expected valid JSON response")
    end
  end

  def test_options_validation(_state) do
    result = Options.new(n: 0, provider: "openai")
    assert {:error, changeset} = result
    assert changeset.errors[:n] != nil

    result = Options.new(temperature: 3.0, provider: "openai")
    assert {:error, changeset} = result
    assert changeset.errors[:temperature] != nil

    result = Options.new(seed: -1, provider: "openai")
    assert {:error, changeset} = result
    assert changeset.errors[:seed] != nil

    result = Options.new(n: 5, provider: "openai")
    assert {:ok, %Options{n: 5}} = result

    result = Options.new(provider: "invalid")
    assert {:error, changeset} = result
    assert changeset.errors[:provider] != nil
  end

  def test_schema_validation(_state) do
    valid_params = %{
      "name" => "John",
      "age" => 30,
      "email" => "john@example.com"
    }

    {:ok, validated} = Schema.validate_output(TestChatSchema, valid_params)
    assert validated.name == "John"
    assert validated.age == 30
    assert validated.email == "john@example.com"

    invalid_params = %{
      "name" => "John",
      "age" => -5,
      "email" => "invalid-email"
    }

    {:error, changeset} = Schema.validate_output(TestChatSchema, invalid_params)
    assert changeset.errors[:age] != nil
    assert changeset.errors[:email] != nil
  end
end

defmodule TestChatSchema do
  @moduledoc false

  import Ecto.Changeset

  @behaviour Rager.Chat.Schema

  @impl true
  def name, do: "User"

  @impl true
  def types,
    do: %{
      name: :string,
      age: :integer,
      email: :string
    }

  @impl true
  def required, do: [:name, :email]

  @impl true
  def changeset(params) do
    {%{}, types()}
    |> cast(params, Map.keys(types()))
    |> validate_required(required())
    |> validate_number(:age, greater_than: 0)
    |> validate_format(:email, ~r/@/)
  end
end
