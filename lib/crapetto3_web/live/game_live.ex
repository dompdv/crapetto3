defmodule Crapetto3Web.GameLive do
  @moduledoc """
  Game LiveView - handles both game viewing and player participation.
  """
  use Crapetto3Web, :live_view
  import Crapetto3Web.GameTable

  alias Crapetto3.GameServer
  require Logger

  @impl true
  def mount(%{"game_id" => game_id}, _session, socket) do
    if GameServer.game_exists?(game_id) do
      game = GameServer.get_game(game_id)

      if connected?(socket) do
        Logger.info("Broadcast subscribed game:#{game_id}")
        Phoenix.PubSub.subscribe(Crapetto3.PubSub, "game:#{game_id}")
      end

      socket = 
        socket 
        |> assign(game: game, game_id: game_id, countdown: nil)
        |> prepare_game_display_data()

      {:ok, socket}
    else
      {:ok,
       socket
       |> put_flash(:error, "Jeu non trouvé")
       |> push_navigate(to: ~p"/")}
    end
  end

  @impl true
  def handle_event("join_game", %{"pseudo" => pseudo}, socket) do
    game_id = socket.assigns.game_id

    case GameServer.add_player(game_id, pseudo) do
      {:ok, _updated_game, player} ->
        {:noreply, push_navigate(socket, to: ~p"/game/#{game_id}/#{player.id}")}

      {:error, :pseudo_taken} ->
        {:noreply, put_flash(socket, :error, "Ce pseudo est déjà pris")}

      {:error, :game_full} ->
        {:noreply, put_flash(socket, :error, "Le jeu est complet")}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Erreur lors de l'ajout du joueur")}
    end
  end

  @impl true
  def handle_info({:game_updated, game}, socket) do
    socket =
      socket
      |> assign(:game, game)
      |> prepare_game_display_data()

    {:noreply, socket}
  end

  def handle_info({:countdown, countdown}, socket) do
    {:noreply, assign(socket, :countdown, countdown)}
  end

  def handle_info(msg, socket) do
    Logger.info("handle_info Catch_all #{inspect(msg)}")
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <a href="/" class="px-4 text-blue-800 text-xl font-bold">Crapetto</a>
    <div class="bg-gray-50">
      <div class="max-w-6xl mx-auto px-4">
        <div class="bg-white rounded-md shadow-md text-2xl font-bold text-center  p-2">
          <div class=" flex flex-row">
            <div class="grow">Mode Spectateur - Jeu {@game_id |> String.slice(0, 8)}</div>
            <div class="grow">
              <.invite_link
                game_id={@game_id}
                game_state={@game_display.game_state}
                player_count={@game_display.player_count}
              />
            </div>
          </div>

          <%= if @game_display.game_state == :joining do %>
            <.game_table game_id={@game_id} game={@game} game_display={@game_display} />
            <.join_form game_id={@game_id} game={@game} />
          <% end %>

          <%= if @game_display.game_state == :round_pending and @countdown do %>
            <.countdown countdown={@countdown} />
          <% end %>

          <%= if @game_display.game_state == :round_playing do %>
            <.game
              game={@game}
              current_player={nil}
              current_player_data={nil}
              other_players_data={@all_players_data}
              game_display={@game_display}
            />
          <% end %>

          <%= if @game_display.game_state == :round_over do %>
            <.score_table
              game={@game}
              current_player={nil}
              game_display={@game_display}
            />
          <% end %>
          <%= if @game_display.game_state == :over do %>
            <div class="mt-6 text-center">
              <button class="bg-green-600 hover:bg-green-700 text-white font-bold py-3 px-6 rounded-lg transition-colors">
                Partie terminée !!
              </button>
            </div>

            <.score_table
              game={@game}
              game_display={@game_display}
            />
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  # Data preprocessing functions (spectator version)
  defp prepare_game_display_data(%{assigns: %{game: game}} = socket) do
    game_display_data = %{
      game_state: GameServer.state(game),
      players_full: GameServer.players_full(game),
      player_count: GameServer.player_count(game),
      series_count: GameServer.series(game),
      stacks_data: prepare_stacks_data(game),
      match_stats: GameServer.match_stats(game),
      last_event_formatted: format_datetime(GameServer.last_event(game))
    }

    # For spectators, prepare all players data
    all_players_data = 
      GameServer.players_full(game)
      |> Enum.map(fn player ->
        deck = GameServer.get_player_deck(game, player.id)
        %{
          player: player,
          deck: deck,
          ligretto_count: if(deck, do: length(deck.ligretto), else: 0),
          displayed_top: if(deck && length(deck.displayed) > 0, do: hd(deck.displayed), else: nil),
          ligretto_top: if(deck && length(deck.ligretto) > 0, do: hd(deck.ligretto), else: nil)
        }
      end)

    socket
    |> assign(:game_display, game_display_data)
    |> assign(:all_players_data, all_players_data)
  end

  defp prepare_stacks_data(game) do
    stacks = GameServer.stacks(game)
    for stack_id <- 1..16, into: %{} do
      stack = Map.get(stacks, stack_id, [])
      top_card = if length(stack) > 0, do: hd(stack), else: nil
      {stack_id, %{top_card: top_card, is_empty: length(stack) == 0}}
    end
  end

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
