defmodule TemplateTestHarness do
  alias Rager.Context
  alias Rager.Result

  import ExUnit.Assertions

  defmacro __using__(provider: provider) do
    quote do
      use ExUnit.Case, async: true

      setup do
        TemplateTestHarness.setup_template_harness(unquote(provider))
      end

      test "can render a simple template", state do
        TemplateTestHarness.test_simple_template(state)
      end

      test "can render a template with multiple variables", state do
        TemplateTestHarness.test_multiple_variables(state)
      end

      test "handles missing variables in non-strict mode", state do
        TemplateTestHarness.test_missing_variables_non_strict(state)
      end

      test "handles missing variables in strict mode", state do
        TemplateTestHarness.test_missing_variables_strict(state)
      end

      test "handles empty template", state do
        TemplateTestHarness.test_empty_template(state)
      end

      test "handles empty variables", state do
        TemplateTestHarness.test_empty_variables(state)
      end

      test "handles invalid template syntax", state do
        TemplateTestHarness.test_invalid_syntax(state)
      end
    end
  end

  def setup_template_harness(provider, _opts \\ []) do
    context = Context.new()

    %{
      context: context,
      provider: provider
    }
  end

  def template_data do
    %{
      mustache: %{
        simple: "Hello, {{name}}!",
        multiple: "Hello, {{name}}! You have {{count}} messages. Status: {{status}}.",
        missing: "Hello, {{missing_var}}!",
        empty: "",
        with_nested: "Hello, {{user.name}}! Age: {{user.age}}.",
        invalid_syntax: "Hello, {{invalid"
      }
    }
  end

  def get_template(provider, test_name) do
    provider_atom = if is_binary(provider), do: String.to_atom(provider), else: provider
    template_data()[provider_atom][test_name]
  end

  def test_simple_template(state) do
    template = get_template(state.provider, :simple)
    variables = %{"name" => "World"}
    options = [provider: state.provider]

    result = Context.template(state.context, template, variables, options)

    assert {:ok, result = %Result{}} = result
    assert is_binary(result.output)
    assert result.output == "Hello, World!"
    assert result.errors == []
  end

  def test_multiple_variables(state) do
    template = get_template(state.provider, :multiple)
    variables = %{"name" => "Alice", "count" => 5, "status" => "active"}
    options = [provider: state.provider]

    {:ok, result = %Result{}} = Context.template(state.context, template, variables, options)

    assert result.output == "Hello, Alice! You have 5 messages. Status: active."
    assert result.errors == []
  end

  def test_missing_variables_non_strict(state) do
    template = get_template(state.provider, :missing)
    variables = %{}
    options = [provider: state.provider, strict: false]

    {:ok, result = %Result{}} = Context.template(state.context, template, variables, options)

    assert result.output == "Hello, !"
    assert result.errors == []
  end

  def test_missing_variables_strict(state) do
    template = get_template(state.provider, :missing)
    variables = %{}
    options = [provider: state.provider, strict: true]

    {:error, {_error, result = %Result{}}} =
      Context.template(state.context, template, variables, options)

    assert length(result.errors) > 0
    assert is_nil(result.output)
  end

  def test_empty_template(state) do
    template = get_template(state.provider, :empty)
    variables = %{"name" => "World"}
    options = [provider: state.provider]

    {:ok, result = %Result{}} = Context.template(state.context, template, variables, options)

    assert result.output == ""
    assert result.errors == []
  end

  def test_empty_variables(state) do
    template = get_template(state.provider, :simple)
    variables = %{}
    options = [provider: state.provider, strict: false]

    {:ok, result = %Result{}} = Context.template(state.context, template, variables, options)

    assert result.output == "Hello, !"
    assert result.errors == []
  end

  def test_invalid_syntax(state) do
    template = get_template(state.provider, :invalid_syntax)
    variables = %{"name" => "World"}
    options = [provider: state.provider]

    {:error, {_error, result = %Result{}}} =
      Context.template(state.context, template, variables, options)

    assert length(result.errors) > 0
    assert is_nil(result.output)
    assert hd(result.errors) =~ "Invalid syntax"
  end
end
