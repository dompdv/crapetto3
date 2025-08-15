defmodule Crapetto3Web.GameLive do
  @moduledoc """
  Game LiveView - handles both game viewing and player participation.
  """

  use Crapetto3Web, :live_view
  alias Crapetto3.GameServer
  require Logger

  @impl true
  def mount(%{"game_id" => game_id}, _session, socket) do
    if GameServer.game_exists?(game_id) do
      game = GameServer.get_game(game_id)

      if connected?(socket) do
        Phoenix.PubSub.subscribe(Crapetto3.PubSub, "game:#{game_id}")
      end

      socket =
        socket
        |> assign(:game, game)
        |> assign(:game_id, game_id)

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
  def handle_info({:game_updated, game}, socket) do
    {:noreply, assign(socket, :game, game)}
  end

  def handle_info(msg, socket) do
    Logger.info("handle_info Catch_all #{msg}")
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-50 py-8">
      <div class="max-w-4xl mx-auto px-4">
        <div class="bg-white rounded-lg shadow-lg p-8">
            <%= render_show_mode(assigns) %>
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

  defp render_show_mode(assigns) do
    ~H"""
    <h1 class="text-3xl font-bold text-center mb-8">
      Jeu <%= @game_id |> String.slice(0, 8) %> - Mode Spectateur
    </h1>

    <.render_invite_link game_id={@game_id} game_state={GameServer.state(@game)} player_count={GameServer.player_count(@game)} />

    <div class="text-center mb-6">
      <span class={[
        "inline-block px-4 py-2 rounded-full text-sm font-medium",
        game_state_class(GameServer.state(@game))
      ]}>
        <%= game_state_text(GameServer.state(@game)) %>
      </span>
    </div>

    <!-- Player slots -->
    <div class="mb-8">
      <h2 class="text-xl font-semibold mb-4">Joueurs (<%= GameServer.player_count(@game) %>/4)</h2>
      <div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
        <%= for i <- 1..4 do %>
          <div class="border-2 border-dashed border-gray-300 rounded-lg p-4 text-center">
            <%= if player = Enum.at(GameServer.players(@game), i-1) do %>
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
    <%= if GameServer.has_room?(@game) && GameServer.state(@game) == :joining do %>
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
        <%= if !GameServer.has_room?(@game) do %>
          <p class="text-lg">Le jeu est complet</p>
          <p class="text-sm">Vous pouvez observer la partie en cours.</p>
        <% else %>
          <%= if GameServer.state(@game) != :pending do %>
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
  defp game_state_class(:joining), do: "bg-yellow-100 text-yellow-800"
  defp game_state_class(:running), do: "bg-green-100 text-green-800"
  defp game_state_class(:hold), do: "bg-orange-100 text-orange-800"
  defp game_state_class(:finished), do: "bg-gray-100 text-gray-800"

  defp game_state_text(:joining), do: "En attente"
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
