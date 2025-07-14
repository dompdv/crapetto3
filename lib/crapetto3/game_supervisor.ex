defmodule Crapetto3.GameSupervisor do
  @moduledoc """
  Dynamic supervisor that manages game server processes.
  """

  use DynamicSupervisor
  alias Crapetto3.{Game, GameServer}

  def start_link(init_arg) do
    DynamicSupervisor.start_link(__MODULE__, init_arg, name: __MODULE__)
  end

  def create_game do
    game = Game.new()

    case DynamicSupervisor.start_child(__MODULE__, {GameServer, game}) do
      {:ok, _pid} -> {:ok, game}
      error -> error
    end
  end

  def get_game(game_id) do
    if GameServer.game_exists?(game_id) do
      {:ok, GameServer.get_game(game_id)}
    else
      {:error, :game_not_found}
    end
  end

  def add_player(game_id, pseudo) do
    if GameServer.game_exists?(game_id) do
      GameServer.add_player(game_id, pseudo)
    else
      {:error, :game_not_found}
    end
  end

  def start_game(game_id) do
    if GameServer.game_exists?(game_id) do
      GameServer.start_game(game_id)
    else
      {:error, :game_not_found}
    end
  end

  def stop_game(game_id) do
    if GameServer.game_exists?(game_id) do
      GameServer.stop_game(game_id)
    else
      {:error, :game_not_found}
    end
  end

  def hold_game(game_id) do
    if GameServer.game_exists?(game_id) do
      GameServer.hold_game(game_id)
    else
      {:error, :game_not_found}
    end
  end

  def resume_game(game_id) do
    if GameServer.game_exists?(game_id) do
      GameServer.resume_game(game_id)
    else
      {:error, :game_not_found}
    end
  end

  @impl true
  def init(_init_arg) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end
end
