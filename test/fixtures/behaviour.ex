defmodule CustomBehaviour do
  @moduledoc """
  A behaviour with types, callbacks, and functions.
  """

  @typedoc "A greeting"
  @type greeting :: String.t()

  @doc "Says hello"
  @callback hello(name :: String.t()) :: greeting()

  @callback optional() :: :ok

  @optional_callbacks optional: 0

  @doc "Greets using the given implementation"
  @spec greet(module()) :: greeting()
  def greet(impl), do: impl.hello("world")
end
