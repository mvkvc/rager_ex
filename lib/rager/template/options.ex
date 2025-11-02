defmodule Rager.Template.Options do
  @moduledoc false

  import Ecto.Changeset

  defstruct [:provider, :strict, :provider_opts]

  @type t() :: %__MODULE__{
          provider: String.t(),
          strict: boolean(),
          provider_opts: map()
        }

  @types %{
    provider: :string,
    strict: :boolean,
    provider_opts: :map
  }

  @spec new(keyword()) :: {:ok, t()} | {:error, Ecto.Changeset.t()}
  def new(opts \\ []) do
    params = %{
      provider: Atom.to_string(Keyword.get(opts, :provider, :mustache)),
      strict: Keyword.get(opts, :strict, false),
      provider_opts: Keyword.get(opts, :provider_opts, %{})
    }

    {%__MODULE__{}, @types}
    |> cast(params, [:provider, :strict, :provider_opts])
    |> validate_required([:provider, :strict, :provider_opts])
    |> validate_inclusion(:provider, ["mustache"])
    |> apply_action(:insert)
  end
end
