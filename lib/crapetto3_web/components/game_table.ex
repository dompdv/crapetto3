defmodule Crapetto3Web.GameTable do
  @moduledoc """
  LiveView components for rendering the Crapetto game board and related UI elements.

  This module provides functions to render the game table, player decks, central stacks,
  score displays, and other game-related interface components used across the application.
  """

  # In Phoenix apps, the line is typically: use MyAppWeb, :html
  use Crapetto3Web, :html

  def game_table(assigns) do
    ~H"""
    <div class="max-w-4xl mx-auto px-4">
      <div class="mb-2">
        <div class="grid grid-cols-2 md:grid-cols-4 gap-4 p-2">
          <%= for i <- 1..4 do %>
            <div class="border-2 border-dashed border-gray-300 rounded-lg p-2 text-center">
              <%= if player = Enum.at(@game_display.players_full, i-1) do %>
                <div class="bg-blue-100 rounded-lg p-3">
                  <div class="font-medium text-blue-800">{player.pseudo}</div>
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
      <div class="text-center text-xs text-gray-500">
        <p>Dernière mise à jour: {@game_display.last_event_formatted}</p>
      </div>
    </div>
    """
  end

  def invite_link(assigns) do
    ~H"""
    <div class="text-center">
      <.button
        id="copy-invitation-link"
        phx-hook="CopyToClipboard"
        data-text={url(Crapetto3Web.Endpoint, ~p"/game/#{@game_id}")}
      >
        <div class="flex flex-row gap-2 items-center">
          Lien d'invitation <span class="hero-clipboard w-4 h-4 mr-2" />
        </div>
      </.button>
      <div id="copy-success-message" class="hidden text-green-600 text-sm mt-2 font-medium">
        Copié dans le presse-papier !
      </div>
    </div>
    """
  end

  def join_form(assigns) do
    ~H"""
    <div class="max-w-4xl mx-auto px-4">
      <form phx-submit="join_game" class="space-y-4">
        <.input name="pseudo" placeholder="Entrez votre pseudo" value="" required />
        <.button type="submit" class="w-full">
          Rejoindre la partie
        </.button>
      </form>
    </div>
    """
  end

  def countdown(assigns) do
    ~H"""
    <div class="flex flex-col items-center justify-center py-8">
      <div class="text-2xl font-medium text-gray-700 mb-4">
        Une nouvelle manche va bientôt démarrer
      </div>
      <div class="text-6xl font-bold text-red-600 animate-pulse">
        {@countdown}
      </div>
      <div class="text-lg text-gray-600 mt-2">
        Tenez-vous prêts !
      </div>
      <div class="mt-4">
        <div class="w-32 h-2 bg-gray-200 rounded-full overflow-hidden">
          <div
            class="h-full bg-red-500 transition-all duration-1000 ease-linear"
            style={"width: #{(6 - @countdown) * 20}%"}
          >
          </div>
        </div>
      </div>
    </div>
    """
  end

  attr :game, :any, required: true
  attr :current_player, :any, default: nil
  attr :current_player_data, :any, default: nil
  attr :other_players_data, :list, default: []
  attr :game_display, :any, required: true
  attr :slot_animations, :map, default: %{}
  def game(assigns) do
    ~H"""
    <div class="max-w-6xl mx-auto p-4 grid grid-cols-4 gap-4 h-screen">
      <div class="col-span-3">
        <div class="mb-8">
          <div class="grid grid-cols-4 gap-2 max-w-md mx-auto">
            <%= for stack_id <- 1..16 do %>
              <div class="flex flex-col items-center">
                <div class={[
                  "w-24 h-36 border-2 border-gray-300 rounded flex items-center justify-center transition-all duration-200",
                  get_animation_class(@slot_animations, "central_stack_#{stack_id}")
                ]}>
                  <%= if stack_data = Map.get(@game_display.stacks_data, stack_id) do %>
                    <%= if stack_data.top_card do %>
                      <.card card={stack_data.top_card} />
                    <% else %>
                      <span class="text-gray-400 text-xs">Vide</span>
                    <% end %>
                  <% else %>
                    <span class="text-gray-400 text-xs">Vide</span>
                  <% end %>
                </div>
              </div>
            <% end %>
          </div>
        </div>
        <%= if @current_player != nil && @current_player_data do %>
          <div class="bottom-4 left-4 right-80">
            <div class="bg-blue-50 p-4 rounded-md border-2 border-blue-200 flex flex-col items-center">
              <div class="flex flex-row gap-2">
                <%= for serie_index <- 1..@game_display.series_count do %>
                  <div class="flex flex-col items-center">
                    <div class={[
                      "w-16 h-24 rounded flex items-center justify-center bg-green-50 transition-all duration-200",
                      get_animation_class(@slot_animations, "current_player_serie_#{serie_index}")
                    ]}>
                      <%= if card = Map.get(@current_player_data.deck.series, serie_index) do %>
                        <.card card={card} event={"serie_#{serie_index}"} />
                      <% else %>
                        <span class="text-gray-400 text-xs">Vide</span>
                      <% end %>
                    </div>
                    <span class="text-xs mt-1 font-bold">
                      {String.slice("AZERTY", serie_index - 1, 1)}
                    </span>
                  </div>
                <% end %>

                <div class="flex flex-col items-center">
                  <div class={[
                    "w-16 h-24 border-2 border-gray-300 rounded flex items-center justify-center bg-red-50 transition-all duration-200",
                    get_animation_class(@slot_animations, "current_player_ligretto")
                  ]}>
                    <%= if @current_player_data.ligretto_top do %>
                      <.card card={@current_player_data.ligretto_top} event="ligretto" />
                    <% else %>
                      <span class="text-gray-400 text-xs">Vide</span>
                    <% end %>
                  </div>
                  <span class="text-xs mt-1 font-bold">I</span>
                  <span class="text-xs mt-1 font-bold">
                    Ligretto ({@current_player_data.ligretto_count})
                  </span>
                </div>

                <div class="flex flex-col items-center">
                  <div class={[
                    "w-16 h-24 border-2 border-gray-300 rounded flex items-center justify-center transition-all duration-200",
                    get_animation_class(@slot_animations, "current_player_displayed")
                  ]}>
                    <%= if @current_player_data.displayed_top do %>
                      <.card card={@current_player_data.displayed_top} event="displayed" />
                    <% else %>
                      <span class="text-gray-400 text-xs">Vide</span>
                    <% end %>
                  </div>
                  <span class="text-xs mt-1 font-bold">O</span>
                  <span class="text-xs mt-1 font-bold">Deck</span>
                </div>

                <div class="flex flex-col items-center">
                  <div
                    class="w-16 h-24 rounded flex bg-black items-center justify-center"
                    phx-click="show_three"
                  >
                    <span class=" text-white text-xs">Retourne</span>
                  </div>
                  <span class="text-xs mt-1 font-bold">P</span>
                  <span class="text-xs mt-1 font-bold"></span>
                </div>

                <div class="flex flex-col items-center">
                  <%= if @current_player_data.is_stuck do %>
                    <div
                      class="w-16 h-16 flex bg-orange-500 items-center justify-center cursor-pointer"
                      phx-click="switch_stuck"
                    >
                      <span class="text-white text-xs text-center">Bloqué</span>
                    </div>
                  <% else %>
                    <div
                      class="w-16 h-16 flex bg-gray-300 items-center justify-center cursor-pointer"
                      phx-click="switch_stuck"
                    >
                      <span class="text-gray-800 text-xs text-center">Pas bloqué</span>
                    </div>
                  <% end %>
                  <span class="text-xs mt-1 font-bold"></span>
                </div>
              </div>
            </div>
          </div>
        <% end %>
      </div>
      <div class="col-span-1 bg-gray-50 p-2 rounded-md">
        <div class="space-y-4">
          <%= for player_data <- @other_players_data do %>
            <div class="bg-white p-2 rounded border">
              <h4 class="text-xs font-medium mb-2">{player_data.player.pseudo}</h4>
              <div class="flex flex-row gap-1">
                <%= for serie_index <- 1..@game_display.series_count do %>
                  <div class="flex flex-col items-center">
                    <div class={[
                      "w-6 h-8 rounded flex items-center justify-center text-xs bg-green-50 transition-all duration-200",
                      get_animation_class(@slot_animations, "other_player_#{player_data.player.id}_serie_#{serie_index}")
                    ]}>
                      <%= if card = Map.get(player_data.deck.series, serie_index) do %>
                        <.card card={card} tiny={true} />
                      <% else %>
                        <span class="text-gray-400 text-xs">{serie_index}</span>
                      <% end %>
                    </div>
                  </div>
                <% end %>

                <div class="flex flex-col items-center">
                  <div class={[
                    "w-6 h-8 border border-gray-300 rounded flex items-center justify-center text-xs bg-red-50 transition-all duration-200",
                    get_animation_class(@slot_animations, "other_player_#{player_data.player.id}_ligretto")
                  ]}>
                    <%= if player_data.ligretto_top do %>
                      <.card card={player_data.ligretto_top} small={true} />
                    <% else %>
                      <span class="text-gray-400">-</span>
                    <% end %>
                  </div>
                  <span class="text-xs text-gray-500">{player_data.ligretto_count}</span>
                </div>
                <div class="flex flex-col items-center">
                  <div class={[
                    "w-6 h-8 border border-gray-300 rounded flex items-center justify-center text-xs transition-all duration-200",
                    get_animation_class(@slot_animations, "other_player_#{player_data.player.id}_displayed")
                  ]}>
                    <%= if player_data.displayed_top do %>
                      <.card card={player_data.displayed_top} small={true} />
                    <% else %>
                      <span class="text-gray-400">-</span>
                    <% end %>
                  </div>
                </div>
              </div>
            </div>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  attr :card, :any
  attr :event, :string, default: nil
  attr :tiny, :boolean, default: false
  attr :small, :boolean, default: false
  # Helper component to render a card
  defp card(assigns) do
    {_player_id, color, number} = assigns.card

    # Pre-compute all CSS classes
    card_classes = [
      "text-white rounded font-bold flex items-center justify-center w-full h-full",
      get_text_size_class(assigns),
      get_bg_color_class(color)
    ]

    assigns =
      assigns
      |> assign(:card_classes, card_classes)
      |> assign(:number, number)

    ~H"""
    <div phx-click={@event} class={@card_classes}>
      {@number}
    </div>
    """
  end

  # Pre-computed CSS class helpers
  defp get_text_size_class(assigns) do
    cond do
      Map.get(assigns, :tiny, false) -> "text-xs"
      Map.get(assigns, :small, false) -> "text-sm"
      true -> "text-lg"
    end
  end

  defp get_bg_color_class(color) do
    case color do
      :red -> "bg-red-500"
      :blue -> "bg-blue-500"
      :green -> "bg-green-500"
      :yellow -> "bg-yellow-500"
      _ -> "bg-gray-500"
    end
  end

  defp get_animation_class(slot_animations, slot_key) do
    if Map.get(slot_animations, slot_key, false) do
      "animate-slot-flash"
    else
      ""
    end
  end

  defp get_player_pseudo_name(player_id, players_full) do
    case Enum.find(players_full, fn p -> p.id == player_id end) do
      nil -> player_id
      player -> player.pseudo
    end
  end

  def score_table(assigns) do
    # Use preprocessed data
    rounds_history = assigns.game_display.match_stats.rounds_history
    players_full = assigns.game_display.players_full
    get_player_pseudo = &get_player_pseudo_name(&1, players_full)

    assigns = assign(assigns, :rounds_history, rounds_history)
    assigns = assign(assigns, :players_full, players_full)
    assigns = assign(assigns, :get_player_pseudo, get_player_pseudo)

    ~H"""
    <div class="max-w-6xl mx-auto p-6 bg-white rounded-lg shadow-lg">
      <h2 class="text-2xl font-bold text-center mb-6 text-gray-800">
        Récapitulatif des Manches
      </h2>

      <%= if length(@rounds_history) > 0 do %>
        <div class="overflow-x-auto">
          <table class="w-full border-collapse border border-gray-300 mb-6">
            <thead>
              <tr class="bg-gray-100">
                <th class="border border-gray-300 px-4 py-3 text-left font-semibold">Manche</th>
                <%= for player <- @players_full do %>
                  <th class="border border-gray-300 px-4 py-3 text-center font-semibold">
                    {@get_player_pseudo.(player.id)}
                  </th>
                <% end %>
                <th class="border border-gray-300 px-4 py-3 text-center font-semibold bg-yellow-100">
                  Gagnant
                </th>
              </tr>
            </thead>
            <tbody>
              <%= for {round_data, round_index} <- Enum.with_index(@rounds_history, 1) do %>
                <tr class={if rem(round_index, 2) == 0, do: "bg-gray-50", else: "bg-white"}>
                  <td class="border border-gray-300 px-4 py-3 font-medium">
                    Manche {round_index}
                  </td>
                  <%= for player <- @players_full do %>
                    <td class="border border-gray-300 px-4 py-3 text-center">
                      <div class="flex flex-col">
                        <span class="font-medium text-blue-600">
                          {Map.get(round_data.round_scores, player.id, 0)}
                        </span>
                        <span class="text-sm text-gray-600">
                          (Total: {Map.get(round_data.current_scores, player.id, 0)})
                        </span>
                      </div>
                    </td>
                  <% end %>
                  <td class="border border-gray-300 px-4 py-3 text-center bg-yellow-50">
                    <span class="font-bold text-green-600">
                      🏆 {@get_player_pseudo.(round_data.round_winner)}
                    </span>
                  </td>
                </tr>
              <% end %>
            </tbody>
          </table>
        </div>
        <div class="bg-gradient-to-r from-blue-50 to-purple-50 rounded-lg p-6">
          <h3 class="text-xl font-bold text-center mb-4 text-gray-800">
            Classement Actuel
          </h3>
          <div class="grid gap-4 md:grid-cols-2 lg:grid-cols-4">
            <%= for {player, position} <- get_current_standings(@rounds_history, @players_full) do %>
              <div class={[
                "p-4 rounded-lg border-2 text-center",
                case position do
                  1 -> "bg-yellow-100 border-yellow-400"
                  2 -> "bg-gray-100 border-gray-400"
                  3 -> "bg-orange-100 border-orange-400"
                  _ -> "bg-white border-gray-200"
                end
              ]}>
                <div class="text-lg font-bold text-gray-800">
                  {@get_player_pseudo.(player.id)}
                </div>
                <div class={[
                  "text-2xl font-bold mt-2",
                  case position do
                    1 -> "text-yellow-600"
                    2 -> "text-gray-600"
                    3 -> "text-orange-600"
                    _ -> "text-blue-600"
                  end
                ]}>
                  {player.total_score} pts
                </div>
                <div class="text-sm text-gray-600 mt-1">
                  <%= case position do %>
                    <% 1 -> %>
                      🥇 1er
                    <% 2 -> %>
                      🥈 2ème
                    <% 3 -> %>
                      🥉 3ème
                    <% pos -> %>
                      {pos}ème
                  <% end %>
                </div>
                <div class="text-xs text-gray-500 mt-2">
                  Manches gagnées: {player.rounds_won}
                </div>
              </div>
            <% end %>
          </div>
        </div>
      <% else %>
        <div class="text-center py-8 text-gray-600">
          <p class="text-lg">Aucune manche n'a encore été jouée.</p>
        </div>
      <% end %>
    </div>
    """
  end

  # Helper function to get current standings
  defp get_current_standings(rounds_history, players_full) do
    case List.last(rounds_history) do
      nil ->
        # No rounds played yet
        players_full
        |> Enum.map(fn player ->
          %{id: player.id, total_score: 0, rounds_won: 0}
        end)
        |> Enum.with_index(1)

      last_round ->
        # Count rounds won for each player
        rounds_won_count =
          rounds_history
          |> Enum.frequencies_by(& &1.round_winner)

        # Create standings with current scores
        players_full
        |> Enum.map(fn player ->
          total_score = Map.get(last_round.current_scores, player.id, 0)
          rounds_won = Map.get(rounds_won_count, player.id, 0)
          %{id: player.id, total_score: total_score, rounds_won: rounds_won}
        end)
        |> Enum.sort_by(& &1.total_score, :desc)
        |> Enum.with_index(1)
    end
  end
end
