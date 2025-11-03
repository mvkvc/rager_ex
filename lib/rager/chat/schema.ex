defmodule Rager.Chat.Schema do
  @moduledoc false

  import Ecto.Changeset

  @callback name() :: String.t()
  @callback types() :: map()
  @callback required() :: [atom()]
  @callback changeset(map()) :: Ecto.Changeset.t()

  @spec types_to_json_schema(module()) :: map()
  def types_to_json_schema(schema_mod) do
    generate_schema(schema_mod, schema_mod.types(), schema_mod.required())
  end

  @spec validate_output(module(), map()) :: {:ok, map()} | {:error, Ecto.Changeset.t()}
  def validate_output(schema_mod, params) do
    atom_params =
      Enum.into(params, %{}, fn {key, value} ->
        {String.to_atom(key), value}
      end)

    case schema_mod.changeset(atom_params) do
      %{valid?: true} = changeset ->
        apply_action(changeset, :insert)

      changeset ->
        {:error, changeset}
    end
  end

  @spec validate_nested_schema(Ecto.Changeset.t(), atom(), module()) :: Ecto.Changeset.t()
  def validate_nested_schema(changeset, field, schema_mod) do
    case get_field(changeset, field) do
      nil ->
        changeset

      nested_params when is_map(nested_params) ->
        case schema_mod.changeset(nested_params) do
          %{valid?: true} = nested_changeset ->
            put_change(changeset, field, apply_action!(nested_changeset, :insert))

          %{valid?: false} = _nested_changeset ->
            add_error(changeset, field, "invalid nested schema")
        end

      _ ->
        add_error(changeset, field, "expected object")
    end
  end

  defp generate_schema(schema_mod, types, required_fields) do
    properties =
      Enum.map(types, fn {field, type} ->
        schema = type_to_json_schema(type)
        {field, schema}
      end)
      |> Enum.into(%{})

    schema = %{
      "type" => "object",
      "properties" => properties,
      "required" => required_fields
    }

    %{
      "name" => schema_mod.name(),
      "schema" => schema
    }
  end

  defp type_to_json_schema(:string), do: %{"type" => "string"}
  defp type_to_json_schema(:integer), do: %{"type" => "integer"}
  defp type_to_json_schema(:float), do: %{"type" => "number"}
  defp type_to_json_schema(:boolean), do: %{"type" => "boolean"}
  defp type_to_json_schema(:date), do: %{"type" => "string", "format" => "date"}
  defp type_to_json_schema(:time), do: %{"type" => "string", "format" => "time"}
  defp type_to_json_schema(:naive_datetime), do: %{"type" => "string", "format" => "date-time"}
  defp type_to_json_schema(:utc_datetime), do: %{"type" => "string", "format" => "date-time"}

  defp type_to_json_schema({:array, inner_type}) do
    %{
      "type" => "array",
      "items" => type_to_json_schema(inner_type)
    }
  end

  defp type_to_json_schema(schema_mod) when is_atom(schema_mod) do
    types_to_json_schema(schema_mod)
  end

  defp type_to_json_schema(_), do: %{"type" => "string"}
end
