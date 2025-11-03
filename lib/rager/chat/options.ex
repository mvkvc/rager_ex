defmodule Rager.Chat.Options do
  @moduledoc false

  import Ecto.Changeset

  defstruct [
    :provider,
    :url,
    :model,
    :api_key,
    :max_tokens,
    :temperature,
    :n,
    :seed,
    :response_format,
    :provider_opts
  ]

  @type t() :: %__MODULE__{
          provider: String.t(),
          url: String.t(),
          model: String.t(),
          api_key: String.t() | nil,
          max_tokens: pos_integer() | nil,
          temperature: float() | nil,
          n: pos_integer(),
          seed: non_neg_integer() | nil,
          response_format: module() | map() | nil,
          provider_opts: map()
        }

  @types %{
    provider: :string,
    url: :string,
    model: :string,
    api_key: :string,
    max_tokens: :integer,
    temperature: :float,
    n: :integer,
    seed: :integer,
    response_format: :any,
    provider_opts: :map
  }

  @spec new(keyword()) :: {:ok, t()} | {:error, Ecto.Changeset.t()}
  def new(opts \\ []) do
    provider = Keyword.get(opts, :provider, "openai")

    params = %{
      provider: provider,
      url: get_url(provider, opts),
      model: Keyword.get(opts, :model, default_model(provider)),
      api_key: get_api_key(provider, opts),
      max_tokens: Keyword.get(opts, :max_tokens),
      temperature: Keyword.get(opts, :temperature),
      n: Keyword.get(opts, :n, 1),
      seed: Keyword.get(opts, :seed),
      response_format: Keyword.get(opts, :response_format),
      provider_opts: Keyword.get(opts, :provider_opts, %{})
    }

    {%__MODULE__{}, @types}
    |> cast(params, [
      :provider,
      :url,
      :model,
      :api_key,
      :max_tokens,
      :temperature,
      :n,
      :seed,
      :response_format,
      :provider_opts
    ])
    |> validate_required([:provider, :url, :model, :n, :provider_opts])
    |> validate_inclusion(:provider, ["openai", "anthropic"])
    |> validate_number(:max_tokens, greater_than: 0)
    |> validate_number(:temperature, greater_than_or_equal_to: 0.0, less_than_or_equal_to: 2.0)
    |> validate_number(:n, greater_than: 0)
    |> validate_number(:seed, greater_than_or_equal_to: 0)
    |> validate_url(:url)
    |> validate_provider_constraints()
    |> apply_action(:insert)
  end

  @spec get_url(String.t(), keyword()) :: String.t()
  defp get_url("openai", opts) do
    Keyword.get(opts, :url) || System.get_env("OPENAI_URL", "https://api.openai.com/v1")
  end

  defp get_url("anthropic", opts) do
    Keyword.get(opts, :url) || System.get_env("ANTHROPIC_URL", "https://api.anthropic.com/v1")
  end

  defp get_url(_, opts), do: Keyword.get(opts, :url, "https://api.openai.com/v1")

  @spec get_api_key(String.t(), keyword()) :: String.t() | nil
  defp get_api_key("openai", opts) do
    Keyword.get(opts, :api_key) || System.get_env("OPENAI_API_KEY")
  end

  defp get_api_key("anthropic", opts) do
    Keyword.get(opts, :api_key) || System.get_env("ANTHROPIC_API_KEY")
  end

  defp get_api_key(_, opts), do: Keyword.get(opts, :api_key)

  @spec default_model(String.t()) :: String.t()
  defp default_model("openai"), do: "gpt-4o-mini"
  defp default_model("anthropic"), do: "claude-3-5-haiku-20241022"
  defp default_model(_), do: "gpt-4o-mini"

  defp validate_url(changeset, field) do
    case get_field(changeset, field) do
      nil ->
        changeset

      url ->
        case URI.parse(url) do
          %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
            changeset

          _ ->
            add_error(changeset, field, "must be a valid URL")
        end
    end
  end

  defp validate_provider_constraints(changeset) do
    case get_field(changeset, :provider) do
      "anthropic" -> validate_anthropic_constraints(changeset)
      _ -> changeset
    end
  end

  defp validate_anthropic_constraints(changeset) do
    changeset
    |> validate_anthropic_multiple_completions()
    |> validate_anthropic_seed()
  end

  defp validate_anthropic_multiple_completions(changeset) do
    case get_field(changeset, :n) do
      n when is_integer(n) and n > 1 ->
        add_error(changeset, :n, "multiple completions (n > 1) not supported by Anthropic")

      _ ->
        changeset
    end
  end

  defp validate_anthropic_seed(changeset) do
    case get_field(changeset, :seed) do
      nil -> changeset
      _ -> add_error(changeset, :seed, "seed parameter not supported by Anthropic")
    end
  end
end
