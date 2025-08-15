defmodule Crapetto3.Player do
  @moduledoc """
  Player structure.
  """
  defstruct [:id, :pseudo]
  def new(pseudo), do: %__MODULE__{id: UUID.uuid4(), pseudo: pseudo}
end
