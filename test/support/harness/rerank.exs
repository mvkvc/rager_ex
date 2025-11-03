defmodule RerankTestHarness do
  alias Rager.Context
  alias Rager.Result

  import ExUnit.Assertions

  defmacro __using__(opts) do
    quote do
      use ExUnit.Case, async: true

      @provider unquote(Keyword.get(opts, :provider))
      @client_options unquote(Keyword.get(opts, :client_options, []))

      setup do
        RerankTestHarness.setup_rerank_harness(@provider, @client_options)
      end

      test "can rerank simple documents", state do
        RerankTestHarness.test_simple_rerank(state)
      end

      test "can rerank with top_k parameter", state do
        RerankTestHarness.test_rerank_with_top_k(state)
      end

      test "handles missing API key", state do
        RerankTestHarness.test_missing_api_key(state)
      end

      test "handles empty documents list", state do
        RerankTestHarness.test_empty_documents(state)
      end

      test "handles API errors gracefully", state do
        RerankTestHarness.test_api_errors(state)
      end

      test "can rerank with return_documents disabled", state do
        RerankTestHarness.test_rerank_without_returning_documents(state)
      end
    end
  end

  def setup_rerank_harness(provider, client_opts \\ []) do
    context = Context.new(http_client: Rager.Http.Client.Mock, client_opts: client_opts)

    %{
      context: context,
      provider: provider,
      client_options: client_opts
    }
  end

  def test_data do
    %{
      cohere: %{
        query: "What is the capital of the United States?",
        documents: [
          "Carson City is the capital city of the American state of Nevada.",
          "Washington, D.C. is the capital of the United States.",
          "New York City is the most populous city in the United States.",
          "Los Angeles is known for Hollywood and entertainment."
        ]
      }
    }
  end

  def get_test_data(provider, field) do
    provider_atom = if is_binary(provider), do: String.to_atom(provider), else: provider
    test_data()[provider_atom][field]
  end

  def test_simple_rerank(state) do
    query = get_test_data(state.provider, :query)
    documents = get_test_data(state.provider, :documents)
    options = [provider: state.provider]

    result = Context.rerank(state.context, query, documents, options)

    assert {:ok, result = %Result{}} = result
    assert is_struct(result.output, Rager.Rerank.Result)
    assert length(result.output.indices) == length(documents)
    assert length(result.output.scores) == length(documents)
    assert length(result.output.documents) == length(documents)
    assert Enum.all?(result.output.documents, &is_binary/1)
    assert Enum.all?(result.output.scores, &is_float/1)
    assert result.errors == []
  end

  def test_rerank_with_top_k(state) do
    query = get_test_data(state.provider, :query)
    documents = get_test_data(state.provider, :documents)
    options = [provider: state.provider, top_k: 2]

    result = Context.rerank(state.context, query, documents, options)

    assert {:ok, result = %Result{}} = result
    assert length(result.output.indices) == 2
    assert length(result.output.scores) == 2
    assert Enum.all?(result.output.indices, &is_integer/1)
    assert Enum.all?(result.output.scores, &is_float/1)

    scores = result.output.scores
    assert scores == Enum.sort(scores, :desc)
  end

  def test_missing_api_key(state) do
    query = get_test_data(state.provider, :query)
    documents = get_test_data(state.provider, :documents)

    original_key = System.get_env("COHERE_API_KEY")
    System.delete_env("COHERE_API_KEY")

    try do
      options = [provider: state.provider, api_key: nil]
      result = Context.rerank(state.context, query, documents, options)

      assert {:error, {_error, result = %Result{}}} = result
      assert length(result.errors) > 0
      assert is_nil(result.output)
      # With optional API key, the request will proceed but fail with auth error
      assert hd(result.errors) =~ "Authentication error" or hd(result.errors) =~ "auth"
    after
      if original_key, do: System.put_env("COHERE_API_KEY", original_key)
    end
  end

  def test_empty_documents(state) do
    query = get_test_data(state.provider, :query)
    documents = []
    options = [provider: state.provider]

    result = Context.rerank(state.context, query, documents, options)

    assert {:error, {_error, result = %Result{}}} = result
    assert length(result.errors) > 0
    assert is_nil(result.output)
    assert hd(result.errors) =~ "API error"
  end

  def test_api_errors(state) do
    query = get_test_data(state.provider, :query)
    documents = get_test_data(state.provider, :documents)

    options = [provider: state.provider, url: "https://invalid-url.cohere.ai/v1/rerank"]

    result = Context.rerank(state.context, query, documents, options)

    assert {:error, {_error, result = %Result{}}} = result
    assert length(result.errors) > 0
    assert is_nil(result.output)
  end

  def test_rerank_without_returning_documents(state) do
    query = get_test_data(state.provider, :query)
    documents = get_test_data(state.provider, :documents)
    options = [provider: state.provider, return_documents: false]

    result = Context.rerank(state.context, query, documents, options)

    assert {:ok, result = %Result{}} = result
    assert is_struct(result.output, Rager.Rerank.Result)
    assert length(result.output.indices) == length(documents)
    assert length(result.output.scores) == length(documents)
    assert result.output.documents == []
    assert Enum.all?(result.output.scores, &is_float/1)
    assert result.errors == []
  end
end
