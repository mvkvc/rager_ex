defmodule Rager.Search.Provider.ExaTest do
  use SearchTestHarness,
    provider: :exa,
    http_client: Rager.Http.Client.Mock,
    client_options: [
      mock_cache_file: "test/support/cache/search/exa.json",
      mock_fallback_client: Rager.Http.Client.Req
    ],
    provider_options: []
end
