defmodule Crapetto3Web.GameTable do
  # In Phoenix apps, the line is typically: use MyAppWeb, :html
  use Crapetto3Web, :html
  alias Crapetto3.GameServer

  def game_table(assigns) do
    ~H"""
    <div class="max-w-4xl mx-auto px-4">
      <!-- Player slots -->
      <div class="mb-2">
        <div class="grid grid-cols-2 md:grid-cols-4 gap-4 p-2">
          <%= for i <- 1..4 do %>
            <div class="border-2 border-dashed border-gray-300 rounded-lg p-2 text-center">
              <%= if player = Enum.at(GameServer.players(@game), i-1) do %>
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
        <p>Dernière mise à jour: {format_datetime(GameServer.last_event(@game))}</p>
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
    <!-- Join form (only if game has room and is pending) -->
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

  def game(assigns) do
    ~H"""
    <div class="max-w-6xl mx-auto p-4 grid grid-cols-4 gap-4 h-screen">
      <!-- Left columns: Central stacks -->
      <div class="col-span-3">
        <!-- Central stacks grid -->
        <div class="mb-8">
          <div class="grid grid-cols-4 gap-2 max-w-md mx-auto">
            <%= for stack_id <- 1..12 do %>
              <div class="flex flex-col items-center">
                <div class="w-24 h-36 border-2 border-gray-300 rounded flex items-center justify-center">
                  <%= if stack = Map.get(GameServer.stacks(@game), stack_id) do %>
                    <%= if length(stack) > 0 do %>
                      <.card card={hd(stack)} />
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
        
    <!-- Current player deck (bottom) -->
        <%= if @current_player != nil do %>
          <div class="bottom-4 left-4 right-80">
            <%= if current_player_deck = GameServer.get_player_deck(@game, @current_player.id) do %>
              <div class="bg-blue-50 p-4 rounded-md border-2 border-blue-200 flex flex-col items-center">
                <h3 class="text-lg font-medium mb-4 text-center">
                  {@current_player.pseudo}
                </h3>

                <div class="flex flex-row gap-2">
                  <%= for serie_index <- 1..GameServer.series(@game) do %>
                    <!-- Series slots -->
                    <div class="flex flex-col items-center">
                      <div class="w-16 h-24 rounded flex items-center justify-center bg-green-50">
                        <%= if card = Map.get(current_player_deck.series, serie_index) do %>
                          <.card card={card} event={"serie_#{serie_index}"} />
                        <% else %>
                          <span class="text-gray-400 text-xs">Vide</span>
                        <% end %>
                      </div>
                      <span class="text-xs mt-1 font-bold">{serie_index}</span>
                    </div>
                  <% end %>

                  <div class="flex flex-col items-center">
                    <!-- Ligretto pile -->
                    <div class="w-16 h-24 border-2 border-gray-300 rounded flex items-center justify-center bg-red-50">
                      <%= if length(current_player_deck.ligretto) > 0 do %>
                        <.card card={hd(current_player_deck.ligretto)} event="ligretto" />
                      <% else %>
                        <span class="text-gray-400 text-xs">Vide</span>
                      <% end %>
                    </div>
                    <span class="text-xs mt-1 font-bold">8</span>
                    <span class="text-xs mt-1 font-bold">
                      Ligretto ({length(current_player_deck.ligretto)})
                    </span>
                  </div>

                  <div class="flex flex-col items-center">
                    <!-- Displayed cards -->
                    <div class="w-16 h-24 border-2 border-gray-300 rounded flex items-center justify-center">
                      <%= if length(current_player_deck.displayed) > 0 do %>
                        <.card card={hd(current_player_deck.displayed)} event="displayed" />
                      <% else %>
                        <span class="text-gray-400 text-xs">Vide</span>
                      <% end %>
                    </div>
                    <span class="text-xs mt-1 font-bold">9</span>
                    <span class="text-xs mt-1 font-bold">Deck</span>
                  </div>

                  <div class="flex flex-col items-center">
                    <!-- Displayed cards -->
                    <div
                      class="w-16 h-24 rounded flex bg-black items-center justify-center"
                      phx-click="show_three"
                    >
                      <span class=" text-white text-xs">Retourne</span>
                    </div>
                    <span class="text-xs mt-1 font-bold">0</span>
                    <span class="text-xs mt-1 font-bold"></span>
                  </div>

                  <div class="flex flex-col items-center">
                    <!-- Stuck/Unstuck button -->
                    <%= if GameServer.is_player_stuck?(@game, @current_player.id) do %>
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
            <% end %>
          </div>
        <% end %>
      </div>
      
    <!-- Right column: Other players -->
      <div class="col-span-1 bg-gray-50 p-2 rounded-md">
        <div class="space-y-4">
          <%= for player <- GameServer.players_full(@game) do %>
            <%= if @current_player == nil or player.id != @current_player.id do %>
              <%= if player_deck = GameServer.get_player_deck(@game, player.id) do %>
                <div class="bg-white p-2 rounded border">
                  <h4 class="text-xs font-medium mb-2">{player.pseudo}</h4>
                  <div class="flex flex-row gap-1">
                    <%= for serie_index <- 1..GameServer.series(@game) do %>
                      <!-- Series for other players (smaller) -->
                      <div class="flex flex-col items-center">
                        <div class="w-6 h-8  rounded flex items-center justify-center text-xs bg-green-50">
                          <%= if card = Map.get(player_deck.series, serie_index) do %>
                            <.card card={card} tiny={true} />
                          <% else %>
                            <span class="text-gray-400 text-xs">{serie_index}</span>
                          <% end %>
                        </div>
                      </div>
                    <% end %>

                    <div class="flex flex-col items-center">
                      <!-- Ligretto -->
                      <div class="w-6 h-8 border border-gray-300 rounded flex items-center justify-center text-xs bg-red-50">
                        <%= if length(player_deck.ligretto) > 0 do %>
                          <.card card={hd(player_deck.ligretto)} small={true} />
                        <% else %>
                          <span class="text-gray-400">-</span>
                        <% end %>
                      </div>
                      <span class="text-xs text-gray-500">{length(player_deck.ligretto)}</span>
                    </div>
                    <div class="flex flex-col items-center">
                      <!-- Displayed -->
                      <div class="w-6 h-8  border border-gray-300 rounded flex items-center justify-center text-xs">
                        <%= if length(player_deck.displayed) > 0 do %>
                          <.card card={hd(player_deck.displayed)} small={true} />
                        <% else %>
                          <span class="text-gray-400">-</span>
                        <% end %>
                      </div>
                    </div>
                  </div>
                </div>
              <% end %>
            <% end %>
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
    small = Map.get(assigns, :small, false)
    tiny = Map.get(assigns, :tiny, false)
    {_player_id, color, number} = assigns.card

    bg_color =
      case color do
        :red -> "bg-red-500"
        :blue -> "bg-blue-500"
        :green -> "bg-green-500"
        :yellow -> "bg-yellow-500"
        _ -> "bg-gray-500"
      end

    text_size =
      cond do
        tiny -> "text-xs"
        small -> "text-sm"
        true -> "text-lg"
      end

    assigns = assign(assigns, :bg_color, bg_color)
    assigns = assign(assigns, :text_size, text_size)
    assigns = assign(assigns, :number, number)

    ~H"""
    <div
      phx-click={@event}
      class={[
        "text-white rounded font-bold flex items-center justify-center w-full h-full",
        @text_size,
        @bg_color
      ]}
    >
      {@number}
    </div>
    """
  end

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
