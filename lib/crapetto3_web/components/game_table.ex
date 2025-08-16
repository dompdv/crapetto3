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
          <div class="text-center text-xs text-gray-500">
            <p>Dernière mise à jour: <%= format_datetime(@game.last_event) %></p>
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
      <div         class="flex flex-row gap-2 items-center">

       Lien d'invitation <span class="hero-clipboard w-4 h-4 mr-2"/>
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
          <.input
            name="pseudo"
            placeholder="Entrez votre pseudo"
            value=""
            required
          />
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
        <%= @countdown %>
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

  defp format_datetime(datetime) do
    datetime
    |> DateTime.truncate(:second)
    |> DateTime.to_string()
    |> String.replace("T", " ")
    |> String.replace("Z", "")
  end
end
