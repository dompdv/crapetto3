defmodule Crapetto3Web.GameLive do
  @moduledoc """
  Game LiveView - handles both game viewing and player participation.
  """

  use Crapetto3Web, :live_view
  alias Crapetto3.{GameSupervisor, Game}

  @impl true
  def mount(%{"game_id" => game_id} = params, _session, socket) do
    player_id = Map.get(params, "player_id")

    case GameSupervisor.get_game(game_id) do
      {:ok, game} ->
        if connected?(socket) do
          Phoenix.PubSub.subscribe(Crapetto3.PubSub, "game:#{game_id}")
        end

        socket =
          socket
          |> assign(:game, game)
          |> assign(:game_id, game_id)
          |> assign(:player_id, player_id)
          |> assign(:current_player, get_current_player(game, player_id))

        {:ok, socket}

      {:error, :game_not_found} ->
        {:ok,
         socket
         |> put_flash(:error, "Jeu non trouvé")
         |> push_navigate(to: ~p"/")}
    end
  end

  @impl true
  def handle_params(%{"game_id" => _game_id} = params, _url, socket) do
    player_id = Map.get(params, "player_id")

    socket =
      socket
      |> assign(:player_id, player_id)
      |> assign(:current_player, get_current_player(socket.assigns.game, player_id))

    {:noreply, socket}
  end

  @impl true
  def handle_event("join_game", %{"pseudo" => pseudo}, socket) do
    game_id = socket.assigns.game_id

    case GameSupervisor.add_player(game_id, pseudo) do
      {:ok, _updated_game, player} ->
        {:noreply, push_patch(socket, to: ~p"/game/#{game_id}/#{player.id}")}

      {:error, :pseudo_taken} ->
        {:noreply, put_flash(socket, :error, "Ce pseudo est déjà pris")}

      {:error, :game_full} ->
        {:noreply, put_flash(socket, :error, "Le jeu est complet")}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Erreur lors de l'ajout du joueur")}
    end
  end

  @impl true
  def handle_event("start_game", _params, socket) do
    game_id = socket.assigns.game_id

    case GameSupervisor.start_game(game_id) do
      {:ok, _updated_game} ->
        {:noreply, socket}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Impossible de démarrer le jeu")}
    end
  end

  @impl true
  def handle_event("stop_game", _params, socket) do
    game_id = socket.assigns.game_id

    case GameSupervisor.stop_game(game_id) do
      {:ok, _updated_game} ->
        {:noreply, socket}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Impossible d'arrêter le jeu")}
    end
  end

  @impl true
  def handle_info({:game_updated, game}, socket) do
    socket =
      socket
      |> assign(:game, game)
      |> assign(:current_player, get_current_player(game, socket.assigns.player_id))

    {:noreply, socket}
  end

  @impl true
  def handle_info({:player_joined, _player}, socket) do
    # Game state is already updated via :game_updated message
    {:noreply, socket}
  end

  @impl true
  def handle_info({:game_started, _game}, socket) do
    # Game state is already updated via :game_updated message
    {:noreply, socket}
  end

  @impl true
  def handle_info({:game_stopped, _game}, socket) do
    # Game state is already updated via :game_updated message
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-50 py-8">
      <div class="max-w-4xl mx-auto px-4">
        <div class="bg-white rounded-lg shadow-lg p-8">
          <h1 class="text-3xl font-bold text-center mb-8">
            Jeu <%= @game.id |> String.slice(0, 8) %>
          </h1>

          <div class="text-center mb-6">
            <span class={[
              "inline-block px-4 py-2 rounded-full text-sm font-medium",
              game_state_class(@game.state)
            ]}>
              <%= game_state_text(@game.state) %>
            </span>
          </div>

          <!-- Player slots -->
          <div class="mb-8">
            <h2 class="text-xl font-semibold mb-4">Joueurs (<%= Game.player_count(@game) %>/4)</h2>
            <div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
              <%= for i <- 1..4 do %>
                <div class="border-2 border-dashed border-gray-300 rounded-lg p-4 text-center">
                  <%= if player = Enum.at(@game.player_list, i-1) do %>
                    <div class="bg-blue-100 rounded-lg p-3">
                      <div class="font-medium text-blue-800"><%= player.pseudo %></div>
                      <%= if @current_player && @current_player.id == player.id do %>
                        <div class="text-xs text-blue-600 mt-1">(Vous)</div>
                      <% end %>
                    </div>
                  <% else %>
                    <div class="text-gray-500">
                      <div class="text-2xl mb-2">👤</div>
                      <div class="text-sm">Libre</div>
                    </div>
                  <% end %>
                </div>
              <% end %>
            </div>
          </div>

          <!-- Join form (only if not a player and game has room) -->
          <%= if !@current_player && Game.has_room?(@game) && @game.state == :pending do %>
            <div class="mb-6">
              <form phx-submit="join_game" class="space-y-4">
                <.input
                  name="pseudo"
                  label="Votre pseudo"
                  placeholder="Entrez votre pseudo"
                  value=""
                  required
                />
                <.button type="submit" class="w-full">
                  Rejoindre
                </.button>
              </form>
            </div>
          <% end %>

          <!-- Player actions -->
          <%= if @current_player do %>
            <div class="text-center mb-6">
              <div class="mb-4">
                <span class="text-lg font-medium">Vous jouez en tant que: </span>
                <span class="text-lg font-bold text-blue-600"><%= @current_player.pseudo %></span>
              </div>

              <%= if Game.can_start?(@game) do %>
                <.button phx-click="start_game" class="bg-green-600 hover:bg-green-700">
                  Démarrer
                </.button>
              <% end %>

              <%= if Game.can_stop?(@game) do %>
                <.button phx-click="stop_game" class="bg-red-600 hover:bg-red-700">
                  Stop
                </.button>
              <% end %>
            </div>
          <% else %>
            <%= if !Game.has_room?(@game) do %>
              <div class="text-center text-gray-600">
                <p class="text-lg">Mode spectateur</p>
                <p class="text-sm">Le jeu est complet, vous pouvez observer la partie.</p>
              </div>
            <% end %>
          <% end %>

          <!-- Game info -->
          <div class="text-center text-sm text-gray-500">
            <p>Dernière mise à jour: <%= format_datetime(@game.last_event) %></p>
          </div>
        </div>
      </div>
    </div>
    """
  end

  # Helper functions

  defp get_current_player(_game, nil), do: nil

  defp get_current_player(game, player_id) do
    Enum.find(game.player_list, fn player -> player.id == player_id end)
  end

  defp game_state_class(:pending), do: "bg-yellow-100 text-yellow-800"
  defp game_state_class(:running), do: "bg-green-100 text-green-800"
  defp game_state_class(:finished), do: "bg-gray-100 text-gray-800"

  defp game_state_text(:pending), do: "En attente"
  defp game_state_text(:running), do: "En cours"
  defp game_state_text(:finished), do: "Terminé"

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
