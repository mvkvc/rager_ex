defmodule RagerTest.Http.Client.ReqTest do
  use RagerTestHarness.Http,
    adapter: Rager.Http.Client.Mock,
    request_options: [
      mock_cache_file: "test/support/cache/http/req.json",
      mock_fallback_client: Rager.Http.Client.Req
    ]
end
