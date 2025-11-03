defmodule Rager do
  @moduledoc """
  Documentation for `Rager`.
  """

  @type operation() :: :template | :search | :rerank

  @type options() ::
          Rager.Template.Options.t()
          | Rager.Search.Options.t()
          | Rager.Rerank.Options.t()

  @type input() ::
          Rager.Template.Provider.input()
          | Rager.Search.Provider.input()
          | Rager.Rerank.Provider.input()

  @type output() ::
          Rager.Template.Provider.output()
          | Rager.Search.Provider.output()
          | Rager.Rerank.Provider.output()

  @type error() ::
          Rager.Template.Provider.error()
          | Rager.Search.Provider.error()
          | Rager.Rerank.Provider.error()
end
