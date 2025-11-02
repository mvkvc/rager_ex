defmodule Rager.Search.Options do
  @moduledoc false

  import Ecto.Changeset

  defstruct [:n, :provider, :provider_opts, :api_key]

  @type t() :: %__MODULE__{
          n: pos_integer(),
          provider: String.t(),
          provider_opts: map(),
          api_key: String.t() | nil
        }

  @types %{
    n: :integer,
    provider: :string,
    provider_opts: :map,
    api_key: :string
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
    |> cast(params, [:n, :provider, :provider_opts, :api_key])
    |> validate_required([:n, :provider, :provider_opts])
    |> validate_number(:n, greater_than: 0)
    |> validate_inclusion(:provider, ["exa"])
    |> apply_action(:insert)
  end
end
