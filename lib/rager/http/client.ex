defmodule Rager.Http.Client do
  @moduledoc false

  alias Rager.Http.Request
  alias Rager.Http.Response

  @callback make_request(request :: Request.t()) :: Response.t()
end
