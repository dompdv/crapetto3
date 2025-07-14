defmodule Crapetto3.GameServer do
  @moduledoc """
  GenServer that manages a single game instance.
  """

  use GenServer
  alias Crapetto3.Game

  @timeout :timer.hours(1)
  @inactivity_check_interval :timer.minutes(1)
  @inactivity_timeout :timer.hours(1)

  # Client API

  def start_link(%Game{} = game) do
    GenServer.start_link(__MODULE__, game, name: via_tuple(game.id))
  end

  def add_player(game_id, pseudo) do
    GenServer.call(via_tuple(game_id), {:add_player, pseudo})
  end

  def start_game(game_id) do
    GenServer.call(via_tuple(game_id), :start_game)
  end

  def stop_game(game_id) do
    GenServer.call(via_tuple(game_id), :stop_game)
  end

  def hold_game(game_id) do
    GenServer.call(via_tuple(game_id), :hold_game)
  end

  def resume_game(game_id) do
    GenServer.call(via_tuple(game_id), :resume_game)
  end

  def get_game(game_id) do
    GenServer.call(via_tuple(game_id), :get_game)
  end

  def game_exists?(game_id) do
    case Registry.lookup(Crapetto3.GameRegistry, game_id) do
      [{_pid, _}] -> true
      [] -> false
    end
  end

  # Server callbacks

  @impl true
  def init(game) do
    schedule_inactivity_check()
    Phoenix.PubSub.broadcast(Crapetto3.PubSub, "game:#{game.id}", {:game_updated, game})
    {:ok, game, @timeout}
  end

  @impl true
  def handle_call({:add_player, pseudo}, _from, game) do
    case Game.add_player(game, pseudo) do
      {:ok, updated_game, player} ->
        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_updated, updated_game}
        )

        Phoenix.PubSub.broadcast(Crapetto3.PubSub, "game:#{game.id}", {:player_joined, player})
        {:reply, {:ok, updated_game, player}, updated_game, @timeout}

      error ->
        {:reply, error, game, @timeout}
    end
  end

  @impl true
  def handle_call(:start_game, _from, game) do
    case Game.start_game(game) do
      {:ok, updated_game} ->
        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_updated, updated_game}
        )

        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_started, updated_game}
        )

        {:reply, {:ok, updated_game}, updated_game, @timeout}

      error ->
        {:reply, error, game, @timeout}
    end
  end

  @impl true
  def handle_call(:stop_game, _from, game) do
    case Game.stop_game(game) do
      {:ok, updated_game} ->
        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_updated, updated_game}
        )

        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_stopped, updated_game}
        )

        {:reply, {:ok, updated_game}, updated_game, @timeout}

      error ->
        {:reply, error, game, @timeout}
    end
  end

  @impl true
  def handle_call(:hold_game, _from, game) do
    case Game.hold_game(game) do
      {:ok, updated_game} ->
        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_updated, updated_game}
        )

        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_held, updated_game}
        )

        {:reply, {:ok, updated_game}, updated_game, @timeout}

      error ->
        {:reply, error, game, @timeout}
    end
  end

  @impl true
  def handle_call(:resume_game, _from, game) do
    case Game.resume_game(game) do
      {:ok, updated_game} ->
        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_updated, updated_game}
        )

        Phoenix.PubSub.broadcast(
          Crapetto3.PubSub,
          "game:#{game.id}",
          {:game_resumed, updated_game}
        )

        {:reply, {:ok, updated_game}, updated_game, @timeout}

      error ->
        {:reply, error, game, @timeout}
    end
  end

  @impl true
  def handle_call(:get_game, _from, game) do
    {:reply, game, game, @timeout}
  end

  @impl true
  def handle_info(:timeout, game) do
    {:stop, :normal, game}
  end

  @impl true
  def handle_info(:inactivity_check, game) do
    current_time = DateTime.utc_now()
    time_since_last_event = DateTime.diff(current_time, game.last_event, :millisecond)

    if time_since_last_event > @inactivity_timeout do
      {:stop, :normal, game}
    else
      schedule_inactivity_check()
      {:noreply, game, @timeout}
    end
  end

  # Private functions

  defp via_tuple(game_id) do
    {:via, Registry, {Crapetto3.GameRegistry, game_id}}
  end

  defp schedule_inactivity_check do
    Process.send_after(self(), :inactivity_check, @inactivity_check_interval)
  end
end
