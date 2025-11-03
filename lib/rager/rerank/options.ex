defmodule Rager.Rerank.Options do
  @moduledoc false

  import Ecto.Changeset

  defstruct [:provider, :api_key, :url, :top_k, :return_documents, :provider_opts]

  @type t() :: %__MODULE__{
          provider: String.t(),
          api_key: String.t() | nil,
          url: String.t(),
          top_k: pos_integer() | nil,
          return_documents: boolean() | nil,
          provider_opts: map()
        }

  @types %{
    provider: :string,
    api_key: :string,
    url: :string,
    top_k: :integer,
    return_documents: :boolean,
    provider_opts: :map
  }

  @spec new(keyword()) :: {:ok, t()} | {:error, Ecto.Changeset.t()}
  def new(opts \\ []) do
    params = %{
      provider: Atom.to_string(Keyword.get(opts, :provider, :cohere)),
      api_key: Keyword.get(opts, :api_key),
      url: Keyword.get(opts, :url, "https://api.cohere.ai/v1/rerank"),
      top_k: Keyword.get(opts, :top_k),
      return_documents: Keyword.get(opts, :return_documents, true),
      provider_opts: Keyword.get(opts, :provider_opts, %{})
    }

    {%__MODULE__{}, @types}
    |> cast(params, [:provider, :api_key, :url, :top_k, :return_documents, :provider_opts])
    |> validate_required([:provider, :url, :provider_opts])
    |> validate_inclusion(:provider, ["cohere"])
    |> validate_number(:top_k, greater_than: 0)
    |> validate_url(:url)
    |> apply_action(:insert)
  end

  @spec validate_url(Ecto.Changeset.t(), atom()) :: Ecto.Changeset.t()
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
end
