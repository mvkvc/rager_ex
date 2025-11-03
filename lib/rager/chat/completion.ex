defmodule Rager.Chat.Completion do
  @moduledoc false

  defstruct [:content, tool_calls: []]

  @type t :: %__MODULE__{
          content: String.t() | nil,
          tool_calls: [map()]
        }
end
