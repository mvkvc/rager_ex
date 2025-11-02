defmodule Rager.Search.Result do
  @moduledoc false

  @enforce_keys [:url, :title, :content]
  defstruct [:url, :title, :content]

  @type t() :: %__MODULE__{
          url: String.t(),
          title: String.t(),
          content: String.t()
        }
end
