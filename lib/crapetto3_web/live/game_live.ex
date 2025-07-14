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
  def handle_event("hold_game", _params, socket) do
    game_id = socket.assigns.game_id

    case GameSupervisor.hold_game(game_id) do
      {:ok, _updated_game} ->
        {:noreply, socket}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Impossible de mettre en pause le jeu")}
    end
  end

  @impl true
  def handle_event("resume_game", _params, socket) do
    game_id = socket.assigns.game_id

    case GameSupervisor.resume_game(game_id) do
      {:ok, _updated_game} ->
        {:noreply, socket}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Impossible de reprendre le jeu")}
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
          <%= if @player_id do %>
            <!-- Mode Player -->
            <%= render_player_mode(assigns) %>
          <% else %>
            <!-- Mode Show (Spectateur) -->
            <%= render_show_mode(assigns) %>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  defp render_invite_link(assigns) do
    ~H"""
    <%= if @game_state == :pending and @player_count < 4 do %>
    <div class="text-center mb-6">
      <.button
        id="copy-invitation-link"
        phx-hook="CopyToClipboard"
        data-text={url(Crapetto3Web.Endpoint, ~p"/game/#{@game_id}")}
      >
        Cliquer ici pour copier le lien d'invitation
      </.button>
      <div id="copy-success-message" class="hidden text-green-600 text-sm mt-2 font-medium">
        ✓ Lien copié dans le presse-papier !
      </div>
    </div>
    <% end %>
    """
  end

  defp render_player_mode(assigns) do
    ~H"""
    <h1 class="text-3xl font-bold text-center mb-8">
      jeu <%= @game.id |> String.slice(0, 8) %> - Mode Joueur
    </h1>

    <.render_invite_link game_id={@game.id} game_state={@game.state} player_count={Game.player_count(@game)} />

    <%= if @current_player do %>
      <!-- Affichage du pseudo du joueur -->
      <div class="text-center mb-6">
        <div class="bg-blue-100 rounded-lg p-6 mb-4">
          <div class="text-2xl font-bold text-blue-800 mb-2">
            Pseudo: <%= @current_player.pseudo %>
          </div>
          <div class="text-lg">
            État du jeu:
            <span class={[
              "inline-block px-3 py-1 rounded-full text-sm font-medium ml-2",
              game_state_class(@game.state)
            ]}>
              <%= game_state_text(@game.state) %>
            </span>
          </div>
        </div>
      </div>

      <!-- Actions selon l'état du jeu -->
      <div class="text-center mb-6">
        <%= if @game.state == :pending && Game.player_count(@game) >= 3 do %>
          <.button phx-click="start_game" class="bg-green-600 hover:bg-green-700 text-lg px-8 py-3">
            Démarrer
          </.button>
          <p class="text-sm text-gray-600 mt-2">
            <%= Game.player_count(@game) %> joueur(s) connecté(s) - Vous pouvez démarrer la partie
          </p>
        <% end %>

        <%= if @game.state == :running do %>
          <.button phx-click="hold_game" class="bg-yellow-600 hover:bg-yellow-700 text-lg px-8 py-3 mr-2">
            Pause
          </.button>
          <.button phx-click="stop_game" class="bg-red-600 hover:bg-red-700 text-lg px-8 py-3">
            Stop
          </.button>
          <p class="text-sm text-gray-600 mt-2">
            Partie en cours - Pause pour mettre en attente, Stop pour terminer
          </p>
        <% end %>

        <%= if @game.state == :hold do %>
          <.button phx-click="resume_game" class="bg-green-600 hover:bg-green-700 text-lg px-8 py-3 mr-2">
            Reprendre
          </.button>
          <.button phx-click="stop_game" class="bg-red-600 hover:bg-red-700 text-lg px-8 py-3">
            Stop
          </.button>
          <p class="text-sm text-gray-600 mt-2">
            Partie en pause - Reprendre pour continuer, Stop pour terminer
          </p>
        <% end %>

        <%= if @game.state == :pending && Game.player_count(@game) < 3 do %>
          <div class="bg-yellow-100 rounded-lg p-4">
            <p class="text-yellow-800 font-medium">
              En attente de plus de joueurs...
            </p>
            <p class="text-yellow-700 text-sm">
              <%= Game.player_count(@game) %>/4 joueurs - Il faut au moins 3 joueurs pour commencer
            </p>
          </div>
        <% end %>

        <%= if @game.state == :finished do %>
          <div class="bg-gray-100 rounded-lg p-4">
            <p class="text-gray-800 font-medium">
              Partie terminée
            </p>
          </div>
        <% end %>
      </div>

      <!-- Liste des joueurs (compacte) -->
      <div class="mb-6">
        <h3 class="text-lg font-semibold mb-3 text-center">
          Joueurs dans la partie (<%= Game.player_count(@game) %>/4)
        </h3>
        <div class="grid grid-cols-2 gap-2">
          <%= for player <- @game.players do %>
            <div class={[
              "border rounded-lg p-2 text-center text-sm",
              if(player.id == @current_player.id, do: "bg-blue-50 border-blue-300", else: "bg-gray-50 border-gray-300")
            ]}>
              <%= player.pseudo %>
              <%= if player.id == @current_player.id do %>
                <span class="text-blue-600">(Vous)</span>
              <% end %>
            </div>
          <% end %>
        </div>
      </div>
    <% else %>
      <!-- Joueur non trouvé -->
      <div class="text-center">
        <div class="bg-red-100 rounded-lg p-6 mb-4">
          <h2 class="text-xl font-bold text-red-800 mb-2">Joueur non trouvé</h2>
          <p class="text-red-700">
            Le joueur avec cet ID n'existe pas dans cette partie.
          </p>
        </div>
        <.link navigate={~p"/game/#{@game_id}"} class="text-blue-600 hover:text-blue-800 underline">
          Voir la partie en mode spectateur
        </.link>
      </div>
    <% end %>
    """
  end

  defp render_show_mode(assigns) do
    ~H"""
    <h1 class="text-3xl font-bold text-center mb-8">
      Jeu <%= @game.id |> String.slice(0, 8) %> - Mode Spectateur
    </h1>

    <.render_invite_link game_id={@game.id} game_state={@game.state} player_count={Game.player_count(@game)} />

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
            <%= if player = Enum.at(@game.players, i-1) do %>
              <div class="bg-blue-100 rounded-lg p-3">
                <div class="font-medium text-blue-800"><%= player.pseudo %></div>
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

    <!-- Join form (only if game has room and is pending) -->
    <%= if Game.has_room?(@game) && @game.state == :pending do %>
      <div class="mb-6">
        <h3 class="text-lg font-semibold mb-4 text-center">Rejoindre la partie</h3>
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
    <% else %>
      <div class="text-center text-gray-600 mb-6">
        <%= if !Game.has_room?(@game) do %>
          <p class="text-lg">Le jeu est complet</p>
          <p class="text-sm">Vous pouvez observer la partie en cours.</p>
        <% else %>
          <%= if @game.state != :pending do %>
            <p class="text-lg">La partie a déjà commencé</p>
            <p class="text-sm">Vous pouvez observer la partie en cours.</p>
          <% end %>
        <% end %>
      </div>
    <% end %>

    <!-- Game info -->
    <div class="text-center text-sm text-gray-500">
      <p>Dernière mise à jour: <%= format_datetime(@game.last_event) %></p>
    </div>
    """
  end

  # Helper functions

  defp get_current_player(_game, nil), do: nil

  defp get_current_player(game, player_id) do
    Enum.find(game.players, fn player -> player.id == player_id end)
  end

  defp game_state_class(:pending), do: "bg-yellow-100 text-yellow-800"
  defp game_state_class(:running), do: "bg-green-100 text-green-800"
  defp game_state_class(:hold), do: "bg-orange-100 text-orange-800"
  defp game_state_class(:finished), do: "bg-gray-100 text-gray-800"

  defp game_state_text(:pending), do: "En attente"
  defp game_state_text(:running), do: "En cours"
  defp game_state_text(:hold), do: "En pause"
  defp game_state_text(:finished), do: "Terminé"

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
