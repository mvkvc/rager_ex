defmodule Rager.Chat.Message do
  @moduledoc false

  defstruct [:role, :content]

  @type role :: :system | :user | :assistant
  @type content :: String.t() | list(image_content())
  @type image_content :: %{
          type: :text | :image_url,
          text: String.t() | nil,
          image_url: String.t() | nil
        }

  @type t :: %__MODULE__{
          role: role(),
          content: content()
        }
end
