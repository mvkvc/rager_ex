defmodule RagerTest.Rerank.Provider.CohereTest do
  use RerankTestHarness,
    provider: :cohere,
    http_client: Rager.Http.Client.Mock,
    client_options: [
      mock_cache_file: "test/support/cache/rerank/cohere.json"
    ]
end
