defmodule Rager.Http.Request do
  @moduledoc false

  @derive Jason.Encoder
  @enforce_keys [:url]
  defstruct [
    :url,
    verb: :get,
    headers: %{},
    body: nil,
    timeout: nil,
    stream: false,
    client_options: []
  ]

  @type verb :: :get | :post | :put | :delete | :patch

  @type t() :: %__MODULE__{
          url: String.t(),
          verb: verb(),
          headers: map(),
          body: String.t() | nil,
          timeout: integer() | nil,
          stream: boolean(),
          client_options: keyword()
        }
end
