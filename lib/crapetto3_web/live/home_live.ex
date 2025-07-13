defmodule Crapetto3Web.HomeLive do
  @moduledoc """
  Home page LiveView - displays a button to create a new game.
  """

  use Crapetto3Web, :live_view
  alias Crapetto3.GameSupervisor

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket}
  end

  @impl true
  def handle_event("create_game", _params, socket) do
    IO.inspect(socket, label: "Socket Before Game Creation")

    case GameSupervisor.create_game() do
      {:ok, game} ->
        IO.inspect(game, label: "New Game Created")
        {:noreply, push_navigate(socket, to: ~p"/game/#{game.id}")}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Erreur lors de la création du jeu")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen flex items-center justify-center bg-gray-50">
      <div class="text-center">
        <h1 class="text-4xl font-bold text-gray-900 mb-8">Crapetto</h1>
        <.button
          phx-click="create_game"
          class="bg-blue-600 hover:bg-blue-700 text-white px-8 py-3 text-lg"
        >
          Lancer un nouveau jeu
        </.button>
      </div>
    </div>
    """
  end
end
