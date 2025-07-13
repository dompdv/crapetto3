defmodule Crapetto3.Game do
  @moduledoc """
  Game structure and state management.
  """

  defstruct [
    :id,
    :state,
    :last_event,
    :player_list
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          state: :pending | :running | :finished,
          last_event: DateTime.t(),
          player_list: [Crapetto3.Player.t()]
        }

  @doc """
  Creates a new game with a unique UUID.
  """
  def new do
    %__MODULE__{
      id: UUID.uuid4(),
      state: :pending,
      last_event: DateTime.utc_now(),
      player_list: []
    }
  end

  @doc """
  Adds a player to the game if there's room and the pseudo is available.
  """
  def add_player(%__MODULE__{player_list: players} = game, pseudo) when length(players) < 4 do
    if pseudo_available?(game, pseudo) do
      player = Crapetto3.Player.new(pseudo)

      updated_game = %{
        game
        | player_list: [player | game.player_list],
          last_event: DateTime.utc_now()
      }

      {:ok, updated_game, player}
    else
      {:error, :pseudo_taken}
    end
  end

  def add_player(%__MODULE__{}, _pseudo) do
    {:error, :game_full}
  end

  @doc """
  Checks if a pseudo is available in the game.
  """
  def pseudo_available?(%__MODULE__{player_list: players}, pseudo) do
    not Enum.any?(players, fn player -> player.pseudo == pseudo end)
  end

  @doc """
  Starts the game if conditions are met (3 or 4 players, pending state).
  """
  def start_game(%__MODULE__{state: :pending, player_list: players} = game)
      when length(players) >= 3 do
    {:ok, %{game | state: :running, last_event: DateTime.utc_now()}}
  end

  def start_game(%__MODULE__{}) do
    {:error, :cannot_start}
  end

  @doc """
  Stops the game.
  """
  def stop_game(%__MODULE__{state: :running} = game) do
    {:ok, %{game | state: :finished, last_event: DateTime.utc_now()}}
  end

  def stop_game(%__MODULE__{}) do
    {:error, :cannot_stop}
  end

  @doc """
  Checks if the game has room for more players.
  """
  def has_room?(%__MODULE__{player_list: players}) do
    length(players) < 4
  end

  @doc """
  Gets the number of players in the game.
  """
  def player_count(%__MODULE__{player_list: players}) do
    length(players)
  end

  @doc """
  Checks if a player can start the game.
  """
  def can_start?(%__MODULE__{state: :pending, player_list: players}) do
    length(players) >= 3
  end

  def can_start?(%__MODULE__{}) do
    false
  end

  @doc """
  Checks if a player can stop the game.
  """
  def can_stop?(%__MODULE__{state: :running}) do
    true
  end

  def can_stop?(%__MODULE__{}) do
    false
  end
end
