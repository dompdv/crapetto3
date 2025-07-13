defmodule Crapetto3.Player do
  @moduledoc """
  Player structure.
  """

  defstruct [
    :id,
    :pseudo
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          pseudo: String.t()
        }

  @doc """
  Creates a new player with a unique UUID and the given pseudo.
  """
  def new(pseudo) do
    %__MODULE__{
      id: UUID.uuid4(),
      pseudo: pseudo
    }
  end
end
