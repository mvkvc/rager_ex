defmodule Rager do
  @moduledoc """
  Documentation for `Rager`.
  """

  @type operation() :: :template | :search

  @type options() ::
          Rager.Template.Options.t()
          | Rager.Search.Options.t()

  @type input() ::
          Rager.Template.Provider.input()
          | Rager.Search.Provider.input()

  @type output() ::
          Rager.Template.Provider.output()
          | Rager.Search.Provider.output()

  @type error() ::
          Rager.Template.Provider.error()
          | Rager.Search.Provider.error()
end
