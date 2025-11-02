defmodule Rager.Template.Options do
  @moduledoc false

  defstruct [:provider, :strict]

  @type t() :: %__MODULE__{
          provider: :mustache,
          strict: boolean()
        }

  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      provider: Keyword.get(opts, :provider, :mustache),
      strict: Keyword.get(opts, :strict, false)
    }
  end
end
