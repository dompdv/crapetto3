defmodule Crapetto3Web.PlayerLive do
  @moduledoc """
  Game LiveView - handles both game viewing and player participation.
  """

  use Crapetto3Web, :live_view
  alias Crapetto3.GameServer
  import Crapetto3Web.GameTable
  require Logger

  @key_to_event %{
    "I" => "ligretto",
    "O" => "displayed",
    "P" => "show_three",
    "A" => "serie_1",
    "Z" => "serie_2",
    "E" => "serie_3",
    "R" => "serie_4",
    "T" => "serie_5"
  }
  @impl true
  def mount(%{"game_id" => game_id, "player_id" => player_id}, _session, socket) do
    if GameServer.game_exists?(game_id) do
      game = GameServer.get_game(game_id)

      if connected?(socket) do
        Phoenix.PubSub.subscribe(Crapetto3.PubSub, "game:#{game_id}")
      end

      current_player = get_current_player(game, player_id)

      if current_player == nil do
        {:ok,
         socket
         |> put_flash(:error, "Joueur non trouvé")
         |> push_navigate(to: ~p"/game/#{game_id}")}
      else
        socket =
          socket
          |> assign(:game, game)
          |> assign(:game_id, game_id)
          |> assign(:player_id, player_id)
          |> assign(:current_player, current_player)
          |> assign(:countdown, nil)
          |> prepare_game_display_data()

        {:ok, socket}
      end
    else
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
  def handle_event("start_game", _params, socket) do
    game_id = socket.assigns.game_id
    GameServer.start_game(game_id)
    {:noreply, socket}
  end

  def handle_event("ligretto", _params, socket) do
    case GameServer.play_ligretto(socket.assigns.game_id, socket.assigns.player_id) do
      {:ok, updated_game} ->
        {:noreply, assign(socket, :game, updated_game)}

      {:error, _} ->
        Logger.warning("impossible de jouer le ligretto")
        {:noreply, socket}
    end
  end

  def handle_event("show_three", _params, socket) do
    updated_game = GameServer.show_three(socket.assigns.game_id, socket.assigns.player_id)
    {:noreply, assign(socket, :game, updated_game)}
  end

  def handle_event("displayed", _params, socket) do
    case GameServer.play_displayed(socket.assigns.game_id, socket.assigns.player_id) do
      {:ok, updated_game} ->
        {:noreply, assign(socket, :game, updated_game)}

      {:error, _} ->
        Logger.warning("impossible de jouer le displayed")
        {:noreply, socket}
    end
  end

  def handle_event("serie_" <> r, _params, socket) do
    case Integer.parse(r) do
      :error ->
        {:noreply, socket}

      {s, _} ->
        case GameServer.play_serie(socket.assigns.game_id, socket.assigns.player_id, s) do
          {:ok, updated_game} ->
            {:noreply, assign(socket, :game, updated_game)}

          {:error, _} ->
            Logger.warning("impossible de jouer la serie")
            {:noreply, socket}
        end
    end
  end

  def handle_event("switch_stuck", _params, socket) do
    updated_game =
      GameServer.switch_stuck_player(socket.assigns.game_id, socket.assigns.player_id)

    {:noreply, assign(socket, :game, updated_game)}
  end

  def handle_event("key_press", %{"key" => key}, socket) do
    case Map.get(@key_to_event, String.upcase(key), nil) do
      nil ->
        {:noreply, socket}

      event ->
        handle_event(event, %{}, socket)
    end
  end

  def handle_event("start_next_round", _params, socket) do
    GameServer.start_another_round(socket.assigns.game_id)
    {:noreply, socket}
  end

  def handle_event(event, _unsigned_params, socket) do
    Logger.info("catchall #{inspect(event)}")
    {:noreply, socket}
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
    <div {if @game_display.game_state == :round_playing, do: [{"phx-window-keydown", "key_press"}], else: []}>
      <a href="/" class="px-4 text-blue-800 text-xl font-bold">Crapetto</a>
      <div class="bg-gray-50">
        <div class="max-w-6xl mx-auto px-4">
          <div class="bg-white rounded-md shadow-md text-2xl font-bold text-center  p-2">
            <div class="flex flex-row">
              <div class="grow">
                <span class="text-green-800">{@current_player.pseudo}</span>
                - Jeu {@game_id |> String.slice(0, 8)}
              </div>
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
              <%= if @game_display.can_start do %>
                <div class=" flex flex-row">
                  <button
                    class="grow bg-red-800 text-white font-bold text-lg p-2 m-2 rounded-md"
                    phx-click="start_game"
                  >
                    Démarrez le jeu
                  </button>
                </div>
              <% end %>
            <% end %>

            <%= if @game_display.game_state == :round_pending and @countdown do %>
              <.countdown countdown={@countdown} />
            <% end %>

            <%= if @game_display.game_state == :round_playing do %>
              <.game
                game={@game}
                current_player={@current_player}
                current_player_data={@current_player_data}
                other_players_data={@other_players_data}
                game_display={@game_display}
              />
            <% end %>

            <%= if @game_display.game_state == :round_over do %>
              <.score_table
                game={@game}
                current_player={@current_player}
                game_display={@game_display}
              />
              <!-- Next Round Button -->
              <div class="mt-6 text-center">
                <button
                  class="bg-green-600 hover:bg-green-700 text-white font-bold py-3 px-6 rounded-lg transition-colors"
                  phx-click="start_next_round"
                >
                  Démarrer la Prochaine Manche
                </button>
              </div>
            <% end %>
            <%= if @game_display.game_state == :over do %>
              <div class="mt-6 text-center">
                <button class="bg-green-600 hover:bg-green-700 text-white font-bold py-3 px-6 rounded-lg transition-colors">
                  Partie terminée !!
                </button>
              </div>

              <.score_table
                game={@game}
                current_player={@current_player}
                game_display={@game_display}
              />
            <% end %>
          </div>
        </div>
      </div>
    </div>
    """
  end

  # Helper functions
  defp get_current_player(_game, nil), do: nil

  defp get_current_player(game, player_id) do
    Enum.find(GameServer.players(game), fn player -> player.id == player_id end)
  end

  # Data preprocessing functions
  defp prepare_game_display_data(%{assigns: %{game: game}} = socket) do
    game_display_data = %{
      game_state: GameServer.state(game),
      players_full: GameServer.players_full(game),
      player_count: GameServer.player_count(game),
      can_start: GameServer.can_start?(game),
      series_count: GameServer.series(game),
      stacks_data: prepare_stacks_data(game),
      match_stats: GameServer.match_stats(game),
      last_event_formatted: format_datetime(GameServer.last_event(game))
    }

    socket
    |> assign(:game_display, game_display_data)
    |> prepare_player_deck_data()
  end

  defp prepare_stacks_data(game) do
    stacks = GameServer.stacks(game)

    for stack_id <- 1..16, into: %{} do
      stack = Map.get(stacks, stack_id, [])
      top_card = if not Enum.empty?(stack), do: hd(stack), else: nil
      {stack_id, %{top_card: top_card, is_empty: Enum.empty?(stack)}}
    end
  end

  defp prepare_player_deck_data(
         %{assigns: %{game: game, current_player: current_player}} = socket
       ) do
    if current_player do
      current_player_data = build_current_player_data(game, current_player)
      other_players_data = build_other_players_data(game, current_player.id)

      socket
      |> assign(:current_player_data, current_player_data)
      |> assign(:other_players_data, other_players_data)
    else
      socket
      |> assign(:current_player_data, nil)
      |> assign(:other_players_data, [])
    end
  end

  defp build_current_player_data(game, current_player) do
    current_deck = GameServer.get_player_deck(game, current_player.id)
    player_stuck = GameServer.player_stuck?(game, current_player.id)

    %{
      deck: current_deck,
      is_stuck: player_stuck,
      ligretto_count: get_ligretto_count(current_deck),
      displayed_top: get_displayed_top(current_deck),
      ligretto_top: get_ligretto_top(current_deck)
    }
  end

  defp build_other_players_data(game, current_player_id) do
    GameServer.players_full(game)
    |> Enum.filter(&(&1.id != current_player_id))
    |> Enum.map(&build_other_player_data(game, &1))
  end

  defp build_other_player_data(game, player) do
    deck = GameServer.get_player_deck(game, player.id)

    %{
      player: player,
      deck: deck,
      ligretto_count: get_ligretto_count(deck),
      displayed_top: get_displayed_top(deck),
      ligretto_top: get_ligretto_top(deck)
    }
  end

  defp get_ligretto_count(deck) when is_nil(deck), do: 0
  defp get_ligretto_count(deck), do: length(deck.ligretto)

  defp get_displayed_top(deck) when is_nil(deck), do: nil

  defp get_displayed_top(deck) do
    if not Enum.empty?(deck.displayed), do: hd(deck.displayed), else: nil
  end

  defp get_ligretto_top(deck) when is_nil(deck), do: nil

  defp get_ligretto_top(deck) do
    if not Enum.empty?(deck.ligretto), do: hd(deck.ligretto), else: nil
  end

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
