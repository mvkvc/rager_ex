defmodule Rager.Chat.Provider.OpenAITest do
  use ChatTestHarness,
    provider: "openai",
    client_options: [
      mock_cache_file: "test/support/cache/chat/openai.json"
    ]
end
