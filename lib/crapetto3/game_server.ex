defmodule Crapetto3.GameServer do
  @moduledoc """
  GenServer that manages a single game_state instance.
  """

  use GenServer
  alias Crapetto3.GameState
  require Logger

  @timeout :timer.hours(1)
  @inactivity_check_interval :timer.minutes(1)
  @inactivity_timeout :timer.hours(1)

  # Client API

  def start_link(game_id) do
    GenServer.start_link(__MODULE__, game_id, name: via_tuple(game_id))
  end

  def game_exists?(game_id) do
    case Registry.lookup(Crapetto3.GameRegistry, game_id) do
      [{_pid, _}] -> true
      [] -> false
    end
  end

  def get_game(game_id) do
    GenServer.call(via_tuple(game_id), :get_game)
  end

  # Delegated changing state functions

  @delegated_functions [:add_player, :start_game]

  def add_player(game_id, pseudo), do: call_delegated_function(game_id, :add_player, [pseudo])
  def start_game(game_id), do: call_delegated_function(game_id, :start_game, [])

  # list of players
  defdelegate players(game_state), to: GameState
  # number of players
  defdelegate player_count(game_state), to: GameState
  # Can add another player ?
  defdelegate has_room?(game_state), to: GameState
  # Overall state of the game (:joining,...)
  defdelegate state(game_state), to: GameState
  # Can start ?
  def can_start?(game_state), do: player_count(game_state) > 1

  # Last event date
  defdelegate last_event(game_state), to: GameState
  # Can start ?

  # Server callbacks

  @impl true
  def init(game_id) do
    schedule_inactivity_check()
    game_state = GameState.new(game_id)
    broadcast(game_state, nil)
    {:ok, game_state, @timeout}
  end

  #### Handle Call
  @impl true
  # Handle delegated functions
  def handle_call({:deletegated_function, function, parameters}, _from, game_state) do
    case apply(GameState, function, [game_state | parameters]) do
      # Case of error management
      {:error, _} = error ->
        {:reply, error, game_state, @timeout}

      # Case of error management
      {:ok, updated_game_state, _} = result ->
        broadcast(updated_game_state, {function, parameters})
        {:reply, result, updated_game_state, @timeout}

      # No error management, the function in GameState always return a %GameState{}
      updated_game_state ->
        broadcast(updated_game_state, {function, parameters})
        {:reply, updated_game_state, updated_game_state, @timeout}
    end
  end

  def handle_call(:get_game, _from, game_state) do
    {:reply, game_state, game_state, @timeout}
  end

  @impl true
  def handle_info(:timeout, game_state) do
    {:stop, :normal, game_state}
  end

  def handle_info(:inactivity_check, game_state) do
    current_time = DateTime.utc_now()
    time_since_last_event = DateTime.diff(current_time, game_state.last_event, :millisecond)

    if time_since_last_event > @inactivity_timeout do
      {:stop, :normal, game_state}
    else
      schedule_inactivity_check()
      {:noreply, game_state, @timeout}
    end
  end

  # Private functions
  defp via_tuple(game_id) do
    {:via, Registry, {Crapetto3.GameRegistry, game_id}}
  end

  defp schedule_inactivity_check do
    Process.send_after(self(), :inactivity_check, @inactivity_check_interval)
  end

  defp call_delegated_function(game_id, function, parameters)
       when function in @delegated_functions do
    GenServer.call(via_tuple(game_id), {:deletegated_function, function, parameters})
  end

  ## Broadcast utility functions
  def broadcast(game_state, _message) do
    Phoenix.PubSub.broadcast(
      Crapetto3.PubSub,
      "game:#{game_state.id}",
      {:game_updated, game_state}
    )
  end
end
