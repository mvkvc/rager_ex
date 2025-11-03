defmodule SearchTestHarness do
  alias Rager.Context
  alias Rager.Result
  alias Rager.Search

  import ExUnit.Assertions

  defmacro __using__(opts) do
    quote do
      use ExUnit.Case, async: true

      @provider unquote(Keyword.get(opts, :provider))
      @client_options unquote(Keyword.get(opts, :client_options, []))
      @provider_options unquote(Keyword.get(opts, :provider_options, []))

      setup do
        SearchTestHarness.setup_search_harness(
          @provider,
          @client_options,
          @provider_options
        )
      end

      test "can perform a simple search", state do
        SearchTestHarness.test_simple_search(state)
      end

      test "can perform a search with custom n parameter", state do
        SearchTestHarness.test_custom_n_parameter(state)
      end

      test "validates n parameter is positive", state do
        SearchTestHarness.test_n_validation(state)
      end

      test "validates provider is valid", state do
        SearchTestHarness.test_provider_validation(state)
      end
    end
  end

  def setup_search_harness(provider, client_options, provider_options) do
    context = Context.new(http_client: Rager.Http.Client.Mock, client_opts: client_options)

    {:ok,
     %{
       context: context,
       provider: provider,
       client_options: client_options,
       provider_options: provider_options
     }}
  end

  def test_queries do
    %{
      exa: %{
        simple: "Elixir programming language",
        custom_n: "functional programming"
      }
    }
  end

  def get_query(provider, test_name) do
    provider_atom = if is_binary(provider), do: String.to_atom(provider), else: provider
    test_queries()[provider_atom][test_name]
  end

  def test_simple_search(state) do
    query = get_query(state.provider, :simple)
    options = [provider: state.provider]

    result = Context.search(state.context, query, options)

    assert {:ok, result = %Result{}} = result
    assert is_list(result.output)
    assert length(result.output) > 0
    assert result.errors == []

    first_result = hd(result.output)
    assert %Search.Result{} = first_result
    assert is_binary(first_result.url)
    assert is_binary(first_result.title)
    assert is_binary(first_result.content)
  end

  def test_custom_n_parameter(state) do
    query = get_query(state.provider, :custom_n)
    options = [provider: state.provider, n: 5]

    {:ok, result = %Result{}} = Context.search(state.context, query, options)

    assert is_list(result.output)
    assert length(result.output) <= 5
    assert result.errors == []
  end

  def test_n_validation(_state) do
    result = Search.Options.new(n: 0, provider: :exa)
    assert {:error, changeset} = result
    assert changeset.errors[:n] != nil

    result = Search.Options.new(n: -1, provider: :exa)
    assert {:error, changeset} = result
    assert changeset.errors[:n] != nil

    result = Search.Options.new(n: 5, provider: :exa)
    assert {:ok, %Search.Options{n: 5}} = result
  end

  def test_provider_validation(_state) do
    result = Search.Options.new(provider: :invalid)
    assert {:error, changeset} = result
    assert changeset.errors[:provider] != nil

    result = Search.Options.new(provider: :exa)
    assert {:ok, %Search.Options{provider: "exa"}} = result
  end
end
