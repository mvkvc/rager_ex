defmodule Rager.Chat.Provider.AnthropicTest do
  use ChatTestHarness,
    provider: "anthropic",
    client_options: [
      mock_cache_file: "test/support/cache/chat/anthropic.json"
    ]
end
