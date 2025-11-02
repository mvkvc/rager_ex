defmodule Rager.Http.Client do
  @moduledoc false

  alias Rager.Http.Request
  alias Rager.Http.Response

  @type adapter ::
          Rager.Http.Client.Req
          | Rager.Http.Client.Mock

  @callback make_request(request :: Request.t()) :: Response.t()
end
