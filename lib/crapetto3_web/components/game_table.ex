defmodule Crapetto3Web.GameTable do
  # In Phoenix apps, the line is typically: use MyAppWeb, :html
  use Crapetto3Web, :html
  alias Crapetto3.GameServer

  def game_table(assigns) do
    ~H"""
    <div class="bg-gray-50">
      <div class="max-w-4xl mx-auto px-4">
        <div class="bg-white rounded-md shadow-md p-8">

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


          <!-- Game info -->
          <div class="text-center text-sm text-gray-500">
            <p>Dernière mise à jour: <%= format_datetime(@game.last_event) %></p>
          </div>
        </div>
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
        Cliquer ici pour copier le lien d'invitation
      </.button>
      <div id="copy-success-message" class="hidden text-green-600 text-sm mt-2 font-medium">
        ✓ Lien copié dans le presse-papier !
      </div>
    </div>
    """
  end

  def join_form(assigns) do
    ~H"""
    <!-- Join form (only if game has room and is pending) -->
    <div class="bg-gray-50">
      <div class="max-w-4xl mx-auto px-4">
        <div class="bg-white rounded-md shadow-md p-8">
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
          <%= if GameServer.state(@game) != :joining do %>
            <p class="text-lg">La partie a déjà commencé</p>
            <p class="text-sm">Vous pouvez observer la partie en cours.</p>
          <% end %>
        <% end %>
      </div>
    <% end %>
    </div></div></div>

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
