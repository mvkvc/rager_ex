defmodule Rager.Search.Options do
  @moduledoc false

  import Ecto.Changeset

  defstruct [:provider, :api_key, :n, :provider_opts]

  @type t() :: %__MODULE__{
          provider: String.t(),
          api_key: String.t() | nil,
          n: pos_integer(),
          provider_opts: map()
        }

  @types %{
    provider: :string,
    api_key: :string,
    n: :integer,
    provider_opts: :map
  }

  @spec new(keyword()) :: {:ok, t()} | {:error, Ecto.Changeset.t()}
  def new(opts \\ []) do
    params = %{
      n: Keyword.get(opts, :n, 10),
      provider: Atom.to_string(Keyword.get(opts, :provider, :exa)),
      provider_opts: Keyword.get(opts, :provider_opts, %{}),
      api_key: Keyword.get(opts, :api_key)
    }

    {%__MODULE__{}, @types}
    |> cast(params, [:provider, :api_key, :n, :provider_opts])
    |> validate_required([:provider, :n, :provider_opts])
    |> validate_number(:n, greater_than: 0)
    |> validate_inclusion(:provider, ["exa"])
    |> apply_action(:insert)
  end
end
