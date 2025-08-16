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

      socket = socket |> assign(game: game, game_id: game_id, countdown: nil)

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
    {:noreply, assign(socket, :game, game)}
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
                game_state={GameServer.state(@game)}
                player_count={GameServer.player_count(@game)}
              />
            </div>
          </div>

          <%= if GameServer.state(@game) == :joining do %>
            <.game_table game_id={@game_id} game={@game} />
            <.join_form game_id={@game_id} game={@game} />
          <% end %>

          <%= if GameServer.state(@game) == :round_pending and @countdown do %>
            <.countdown countdown={@countdown} />
          <% end %>

          <%= if GameServer.state(@game) == :round_playing do %>
            <.game game={@game} current_player={nil} n_series={@game.series} />
          <% end %>

          <%= if GameServer.state(@game) == :round_playing do %>
            <.game
              game={@game}
              current_player={nil}
              n_series={@game.series}
              match_stats={GameServer.match_stats(@game)}
            />
          <% end %>

          <%= if GameServer.state(@game) == :round_over do %>
            <.score_table
              game={@game}
              current_player={nil}
              n_series={@game.series}
              match_stats={GameServer.match_stats(@game)}
            />
          <% end %>
          <%= if GameServer.state(@game) == :over do %>
            <div class="mt-6 text-center">
              <button class="bg-green-600 hover:bg-green-700 text-white font-bold py-3 px-6 rounded-lg transition-colors">
                Partie terminée !!
              </button>
            </div>

            <.score_table
              game={@game}
              n_series={@game.series}
              match_stats={GameServer.match_stats(@game)}
            />
          <% end %>
        </div>
      </div>
    </div>
    """
  end
end
