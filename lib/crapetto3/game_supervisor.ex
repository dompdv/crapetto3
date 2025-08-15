defmodule Crapetto3.GameSupervisor do
  @moduledoc """
  Dynamic supervisor that manages game server processes.
  """

  use DynamicSupervisor
  alias Crapetto3.GameServer

  def start_link(init_arg) do
    DynamicSupervisor.start_link(__MODULE__, init_arg, name: __MODULE__)
  end

  def create_game(id) do
    case DynamicSupervisor.start_child(__MODULE__, {GameServer, id}) do
      {:ok, _pid} -> {:ok, id}
      error -> error
    end
  end

  @impl true
  def init(_init_arg) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end
end
