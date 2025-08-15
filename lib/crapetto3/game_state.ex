defmodule Crapetto3.GameState do
  @enforce_keys [:id]

  alias Crapetto3.Player

  defstruct [
    :id,
    :last_event,
    # state :joining = waiting for the players to join. Once the players have joined and the overall game starts, we go to the state :round_pending
    #       :round_pending: waiting for the round to start (next step : :round_playing)
    #       :round_playing  = game is currently playing (when the right conditions are met, go to :round_over)
    #       :round_over = the round is over (there will be a display of the scores. when transitionning from this step, it could go back to :round_pending or to :over)
    #       :over = the overall game is over
    state: :joining,
    # Id of the current winner of the game
    winner: nil,
    # Id of the winner of the overall game (after several Plays)
    overall_winner: nil,
    # Number of players
    num_players: 0,
    # List of the ids of the players
    players: [],
    # Deck of the player %{id_player => player_deck}
    # A card is a tuple {id_player, color, number}, like {"Alice", :red, 5}
    # Colors = :red :blue :green :yellow
    #
    # A player deck is a structure
    # %{
    #   deck : [list of cards that are in the hands of the player, face down]
    #   displayed : [list of cards that have been flipped from the deck of the player 3 by 3. Only the first one is available to play]
    #   ligretto: [list of cards in the ligretto]. The first element of the list is the card which is displayed
    #   series : %{index of the serie => card}. The series are the slots where one card can be put
    # }
    players_decks: %{},
    # Empty slots shared by all players where they create stacks of cards. there are 12 stacks
    # %{id_stack => [list of cards. The first element is the top of the stack]}
    stacks: %{},
    # Keeps track of the number of the last stack played.
    last_stack_played: nil,
    # Number of series for each pkayer (depends of the number of players as stated by the rules)
    series: 0,
    # %{id_player => countdown to be released}. Start at 10
    players_lock: %{},
    # MapSet of stuck players
    stuck_players: [],
    # %{id_player => score}
    players_scores: nil,
    # %{id_player => last_play_score} (score of the last play)
    last_play_score: %{},
    # Score to win the overall game
    score_to_win: 100,
    # Enhanced round tracking
    current_round: 1,
    # List of round winners in order [winner1, winner2, ...]
    round_winners: [],
    # Number of completed rounds
    rounds_played: 0,
    # When the current round started
    round_started_at: nil
  ]

  ######### Game state management ######@
  # Create a new game
  def new(id) do
    update_last_event(%__MODULE__{id: id})
  end

  # Add a player
  def add_player(%__MODULE__{players: players} = game, pseudo) when length(players) < 4 do
    available_pseudo = Enum.all?(players, fn player -> player.pseudo != pseudo end)

    if available_pseudo do
      player = Player.new(pseudo)
      updated_game = game |> set_players([player | game.players]) |> update_last_event()

      {:ok, updated_game, player}
    else
      {:error, :pseudo_taken}
    end
  end

  def add_player(%__MODULE__{}, _pseudo) do
    {:error, :game_full}
  end

  ############ Round Management Functions

  @doc """
  Start a new round. Resets round-specific state and initializes cards.
  """
  def start_new_round(%__MODULE__{} = game_state) do
    game_state
    |> set_state(:round_playing)
    |> reset_round_specific_state()
    |> initialize_series()
    |> initialize_players_decks()
    |> initialize_stacks()
    |> initialize_players_lock()
    |> reset_stuck_players()
  end

  @doc """
  End the current round, update scores and check if match is complete.
  Returns {:continue, updated_game_state} or {:match_complete, updated_game_state}
  """
  def end_round(%__MODULE__{} = game_state, round_winner) do
    updated_game_state =
      game_state
      |> set_state(:round_over)
      |> set_winner(round_winner)
      |> update_score()
      |> add_round_to_history(round_winner)

    if match_complete?(updated_game_state) do
      final_game_state = updated_game_state |> set_state(:over)
      {:match_complete, final_game_state}
    else
      next_round_game_state = prepare_next_round(updated_game_state)
      {:continue, next_round_game_state}
    end
  end

  @doc """
  Check if the match is complete (someone reached the target score).
  """
  def match_complete?(%__MODULE__{players_scores: players_scores, score_to_win: target_score})
      when not is_nil(players_scores) do
    players_scores
    |> Map.values()
    |> Enum.any?(fn score -> score >= target_score end)
  end

  def match_complete?(%__MODULE__{}), do: false

  @doc """
  Get information about the current round.
  """
  def current_round_info(%__MODULE__{} = game_state) do
    %{
      round_number: game_state.current_round,
      state: game_state.state,
      started_at: game_state.round_started_at,
      winner: game_state.winner,
      rounds_played: game_state.rounds_played
    }
  end

  @doc """
  Get the history of completed rounds.
  """
  def round_history(%__MODULE__{round_winners: winners}) do
    winners
    |> Enum.reverse()
    |> Enum.with_index(1)
    |> Enum.map(fn {winner, round_num} ->
      %{round: round_num, winner: winner}
    end)
  end

  @doc """
  Check if a new round can be started.
  """
  def can_start_round?(%__MODULE__{state: state})
      when state in [:round_pending, :round_over],
      do: true

  def can_start_round?(%__MODULE__{}), do: false

  @doc """
  Transition from round_over back to round_pending (for next round setup).
  """
  def prepare_for_next_round(%__MODULE__{state: :round_over} = game_state) do
    {:ok, prepare_next_round(game_state)}
  end

  def prepare_for_next_round(%__MODULE__{}), do: {:error, :invalid_state}

  @doc """
  Get current match statistics.
  """
  def match_stats(%__MODULE__{} = game_state) do
    %{
      total_rounds: game_state.rounds_played,
      current_round: game_state.current_round,
      round_winners: round_history(game_state),
      scores: game_state.players_scores || %{},
      target_score: game_state.score_to_win,
      match_complete: match_complete?(game_state)
    }
  end

  @doc """
  Check if current round is active (cards can be played).
  """
  def round_active?(%__MODULE__{state: :round_playing}), do: true
  def round_active?(%__MODULE__{}), do: false

  @doc """
  Helper functions for state checking.
  """
  def joining?(%__MODULE__{state: :joining}), do: true
  def joining?(%__MODULE__{}), do: false

  def round_pending?(%__MODULE__{state: :round_pending}), do: true
  def round_pending?(%__MODULE__{}), do: false

  def round_over?(%__MODULE__{state: :round_over}), do: true
  def round_over?(%__MODULE__{}), do: false

  def game_over?(%__MODULE__{state: :over}), do: true
  def game_over?(%__MODULE__{}), do: false

  # Private helper functions for round management

  defp reset_round_specific_state(%__MODULE__{} = game_state) do
    %__MODULE__{
      game_state
      | players_decks: %{},
        stacks: %{},
        stuck_players: [],
        players_lock: %{},
        last_stack_played: nil,
        winner: nil
    }
  end

  defp add_round_to_history(%__MODULE__{} = game_state, round_winner) do
    game_state
    |> set_round_winners([round_winner | game_state.round_winners])
    |> set_rounds_played(game_state.rounds_played + 1)
  end

  defp prepare_next_round(%__MODULE__{} = game_state) do
    game_state
    |> set_current_round(game_state.current_round + 1)
    |> set_state(:round_pending)
  end

  ############ New game initialization
  defp initialize_scores(%__MODULE__{} = game_state)
       when game_state.players_scores == nil do
    init_scores = for x <- game_state.players, into: %{}, do: {x, 0}
    set_players_scores(game_state, init_scores)
  end

  defp initialize_scores(%__MODULE__{} = game_state), do: game_state

  defp initialize_series(%__MODULE__{} = game_state) do
    set_series(game_state, Map.get(%{2 => 5, 3 => 4}, game_state.num_players, 3))
  end

  defp all_cards(player) do
    for c <- [:red, :green, :blue, :yellow], n <- 1..10, do: {player, c, n}
  end

  defp create_a_deck(%__MODULE__{} = game_state, player) do
    {ligretto, r_deck} = Enum.split(Enum.shuffle(all_cards(player)), 10)
    {for_series, deck} = Enum.split(r_deck, game_state.series)
    series = 1..game_state.series |> Enum.zip(for_series) |> Map.new()

    %{
      deck: deck,
      ligretto: ligretto,
      series: series,
      displayed: []
    }
  end

  defp initialize_players_decks(%__MODULE__{} = game_state) do
    Enum.reduce(game_state.players, game_state, fn player, current_state ->
      set_a_player_deck(current_state, player, create_a_deck(game_state, player))
    end)
  end

  defp initialize_stacks(%__MODULE__{} = game_state) do
    stacks = for x <- 1..(game_state.num_players * 4), into: %{}, do: {x, []}
    set_stacks(game_state, stacks)
  end

  defp initialize_players_lock(%__MODULE__{} = game_state) do
    locks = for x <- game_state.players, into: %{}, do: {x, 10}
    set_players_lock(game_state, locks)
  end

  def start_game(%__MODULE__{} = game_state) do
    game_state
    |> initialize_scores()
    |> set_state(:round_pending)
  end

  #################### Add and remove players

  # Add a player to the game, only in the :joining state and till 5 players (6 players max)
  def add_player(%__MODULE__{} = game_state, a_player)
      when game_state.state == :joining and game_state.num_players < 6 do
    game_state |> set_players(add_uniq(game_state.players, a_player))
  end

  def add_player(%__MODULE__{} = game_state, _), do: game_state

  # Remove a player from the game
  def remove_player(%__MODULE__{} = game_state, a_player)
      when game_state.state == :joining do
    game_state |> set_players(delete_all(game_state.players, a_player))
  end

  def remove_player(%__MODULE__{} = game_state, _), do: game_state

  ###### Locking management
  # Check if player is locked
  def locked?(%__MODULE__{} = game_state, player) do
    player in game_state.players and Map.has_key?(game_state.players_lock, player)
  end

  # Remaining locked count
  def remaining_locked_count(%__MODULE__{} = game_state, player) do
    Map.get(game_state.players_lock, player, 0)
  end

  # Lock a player
  def lock_player(%__MODULE__{} = game_state, player, countdown) do
    if player in game_state.players,
      do: set_players_lock(game_state, Map.put(game_state.players_lock, player, countdown)),
      else: game_state
  end

  defp decrement_player_countdown(locks, player) do
    if locks[player] == 1,
      # Release the player
      do: Map.delete(locks, player),
      # count down
      else: Map.update!(locks, player, &(&1 - 1))
  end

  # Decrease the countdown of a locked player by 1. Unlock when reaching 0
  def countdown_player(%__MODULE__{} = game_state, player) do
    if locked?(game_state.players_lock, player) do
      set_players_lock(game_state, decrement_player_countdown(game_state.players_lock, player))
    else
      game_state
    end
  end

  ###### Game Actions #################################

  #### Plays
  defp add_ok(r), do: {:ok, r}

  defp update_winning_move(%__MODULE__{} = game_state, false, _), do: game_state

  defp update_winning_move(%__MODULE__{} = game_state, true, player) do
    case end_round(game_state, player) do
      {:match_complete, final_state} -> final_state
      {:continue, next_round_state} -> next_round_state
    end
  end

  # remplir une serie vide d'un joueur avec le ligretto
  defp ligretto_to_series(%__MODULE__{} = game_state, player, location) do
    %{ligretto: ligretto, series: series} = player_deck = get_a_player_deck(game_state, player)

    if series[location] != nil do
      game_state
    else
      [card | new_ligretto] = ligretto

      new_player_deck = %{
        player_deck
        | ligretto: new_ligretto,
          series: Map.put(series, location, card)
      }

      game_state
      |> set_a_player_deck(player, new_player_deck)
      |> update_winning_move(new_ligretto == [], player)
    end
  end

  # retourne 3 cartes (au maximum) du deck vers la pile displayed
  def show_three(%__MODULE__{} = game_state, player) do
    %{deck: deck, displayed: displayed} = player_deck = get_a_player_deck(game_state, player)

    # nothing to turn. The diplayed deck becomes the deck (after being reversed)
    {displayed, deck} =
      if length(deck) == 0, do: {[], Enum.reverse(displayed)}, else: {displayed, deck}

    # turn 3 cardds (or less if there is less than 3 cards in the deck)
    {new_displayed, new_deck} =
      Enum.reduce(
        1..min(3, length(deck)),
        {displayed, deck},
        fn _, {current_disp, current_deck} ->
          [card | r_current_deck] = current_deck
          {[card | current_disp], r_current_deck}
        end
      )

    set_a_player_deck(game_state, player, %{
      player_deck
      | deck: new_deck,
        displayed: new_displayed
    })
  end

  # Vérifie si on peut jouer une carte quelque part
  def playable?(_game_state, {_, _color, 1}), do: true

  # Note: number > 1
  def playable?(%__MODULE__{} = game_state, {_, color, number}) do
    Enum.any?(game_state.stacks, fn
      # Can't play an empty stack, because number != 1
      {_, []} -> false
      # Can play is the top card has the same color and the preceding number
      {_, [{_, c, n} | _]} -> c == color and number == n + 1
    end)
  end

  def playable_stack(%__MODULE__{} = game_state, {_, _color, 1}) do
    game_state.stacks
    |> Enum.filter(fn {_, stack} -> Enum.empty?(stack) end)
    |> Enum.random()
  end

  def playable_stack(%__MODULE__{} = game_state, card) do
    {_, color, number} = card

    game_state.stacks
    |> Enum.filter(fn {_, stack} -> not Enum.empty?(stack) end)
    |> Enum.filter(fn {_, [{_, c, n} | _]} -> c == color and number == n + 1 end)
    |> then(fn
      [] -> false
      possible_stacks -> Enum.random(possible_stacks)
    end)
  end

  # Joue une carte sur une stack
  def play_on_stack(%__MODULE__{} = game_state, card) do
    {stack, stack_content} = playable_stack(game_state, card)

    %{
      game_state
      | stacks: Map.put(game_state.stacks, stack, [card | stack_content]),
        last_stack_played: stack
    }
  end

  # Joue une carte du ligretto
  def play_ligretto(%__MODULE__{} = game_state, player) do
    %{ligretto: ligretto} = player_deck = get_a_player_deck(game_state, player)

    cond do
      not round_active?(game_state) ->
        {:error, game_state}

      ligretto == [] ->
        {:error, game_state}

      playable?(game_state, hd(ligretto)) ->
        [card | r_ligretto] = ligretto
        new_game_state = play_on_stack(game_state, card)
        new_player_deck = %{player_deck | ligretto: r_ligretto}

        new_game_state
        |> set_a_player_deck(player, new_player_deck)
        |> update_winning_move(r_ligretto == [], player)
        |> add_ok()

      true ->
        {:error, game_state}
    end
  end

  # Joue une carte d'une série
  def play_serie(%__MODULE__{} = game_state, player, location) do
    %{series: %{^location => serie} = series} =
      player_deck = get_a_player_deck(game_state, player)

    cond do
      serie == nil ->
        {:error, game_state}

      playable?(game_state, serie) ->
        new_game_state = play_on_stack(game_state, serie)
        new_player_deck = %{player_deck | series: Map.put(series, location, nil)}

        new_game_state
        |> set_a_player_deck(player, new_player_deck)
        |> ligretto_to_series(player, location)
        |> add_ok()

      true ->
        {:error, game_state}
    end
  end

  # Joue le displayed
  def play_displayed(%__MODULE__{} = game_state, player) do
    %{displayed: displayed} = player_deck = get_a_player_deck(game_state, player)

    case displayed do
      [] ->
        {:error, game_state}

      [card | r_displayed] ->
        if playable?(game_state, card) do
          new_game_state = play_on_stack(game_state, card)
          new_player_deck = %{player_deck | displayed: r_displayed}

          new_game_state
          |> set_a_player_deck(player, new_player_deck)
          |> add_ok()
        else
          {:error, game_state}
        end
    end
  end

  ##### Score computation
  def update_score(%__MODULE__{state: :over} = game_state) do
    %__MODULE__{
      state: :over,
      players: players,
      players_scores: players_scores,
      stacks: stacks,
      players_decks: players_decks
    } = game_state

    init_scores = for p <- players, into: %{}, do: {p, 0}
    # Count cards in the stacks per player
    count_stacks =
      stacks
      |> Enum.map(fn {_, stack} -> Enum.map(stack, fn {p, _, _} -> p end) end)
      |> List.flatten()
      |> Enum.frequencies()

    # Default to 0 if no cards
    count_stacks = Map.merge(init_scores, count_stacks)

    # Count number of remaining cards in the ligretto
    ligrettos =
      players_decks
      |> Enum.map(fn {player, %{ligretto: ligretto}} -> {player, length(ligretto)} end)
      |> Map.new()

    # update player scores
    last_play_score =
      for p <- players do
        {p, count_stacks[p] - 2 * ligrettos[p]}
      end
      |> Map.new()

    new_player_scores =
      for p <- players do
        {p, last_play_score[p] + players_scores[p]}
      end
      |> Map.new()

    # Do we have a winner
    sorted_players = Enum.sort(Enum.to_list(new_player_scores), fn {_, x}, {_, y} -> x >= y end)
    {overall_winner, score} = hd(sorted_players)

    if score >= game_state.score_to_win do
      game_state
      |> set_players_scores(new_player_scores)
      |> set_last_play_score(last_play_score)
      |> set_overall_winner(overall_winner)
      |> set_state(:overall_over)
    else
      game_state
      |> set_players_scores(new_player_scores)
      |> set_last_play_score(last_play_score)
    end
  end

  def update_score(game) do
    game
  end

  ##### Manage stuck players

  # Reshuffle a player's deck
  defp reshuffle_a_player_deck(player_deck) do
    %{ligretto: ligretto, deck: deck, displayed: displayed, series: series} = player_deck
    new_deck = Enum.shuffle(ligretto ++ deck ++ displayed ++ Map.values(series))
    {new_ligretto, new_deck} = Enum.split(new_deck, Enum.count(ligretto))
    {temp_series, new_deck} = Enum.split(new_deck, Enum.count(series))

    %{
      player_deck
      | ligretto: new_ligretto,
        deck: new_deck,
        displayed: [],
        series: Map.keys(series) |> Enum.zip(temp_series) |> Map.new()
    }
  end

  defp switch_stuck_players_field(%__MODULE__{} = game_state, a_player) do
    if a_player in game_state.stuck_players,
      do: game_state |> set_stuck_players(delete_all(game_state.stuck_players, a_player)),
      else: game_state |> set_stuck_players(add_uniq(game_state.stuck_players, a_player))
  end

  def trigger_global_reshuffling(%__MODULE__{} = game_state)
      when length(game_state.stuck_players) == game_state.num_players do
    Enum.reduce(
      game_state.players_decks,
      game_state,
      fn {player, player_deck}, current_game_state ->
        current_game_state |> set_a_player_deck(player, reshuffle_a_player_deck(player_deck))
      end
    )
    |> reset_stuck_players()
  end

  def trigger_global_reshuffling(%__MODULE__{} = game_state) do
    game_state
  end

  # Switch a player's state from stuck to unstuck and vice versa
  # If all the players are stuck, then all their cards are reshuffled
  def switch_stuck_player(%__MODULE__{} = game_state, a_player) do
    game_state |> switch_stuck_players_field(a_player)
  end

  ####### to be used ?????
  def get_ligretto_top(%__MODULE__{} = game_state, player) do
    case game_state.players_decks[player].ligretto do
      [] -> nil
      [card | _] -> card
    end
  end

  # USED ?
  def get_displayed_top(%__MODULE__{} = game_state, player) do
    case game_state.players_decks[player].displayed do
      [] -> nil
      [card | _] -> card
    end
  end

  # USED ?
  def get_series(%__MODULE__{} = game_state, player) do
    for {n, serie} <- game_state.players_decks[player].series do
      case serie do
        nil -> {n, nil}
        card -> {n, card}
      end
    end
  end

  #### Setter & Getters
  defp set_state(%__MODULE__{} = game_state, new_state) do
    %__MODULE__{game_state | state: new_state}
  end

  defp set_winner(%__MODULE__{} = game_state, new_winner) do
    %__MODULE__{game_state | winner: new_winner}
  end

  defp set_overall_winner(%__MODULE__{} = game_state, new_overall_winner) do
    %__MODULE__{game_state | overall_winner: new_overall_winner}
  end

  defp set_players(%__MODULE__{} = game_state, players) do
    %__MODULE__{game_state | players: players, num_players: length(players)}
  end

  def get_a_player_deck(%__MODULE__{} = game_state, player) do
    game_state.players_decks[player]
  end

  defp set_a_player_deck(%__MODULE__{} = game_state, player, new_deck) do
    %__MODULE__{
      game_state
      | players_decks: Map.put(game_state.players_decks, player, new_deck)
    }
  end

  defp set_stacks(%__MODULE__{} = game_state, new_stacks) do
    %__MODULE__{game_state | stacks: new_stacks}
  end

  defp set_series(%__MODULE__{} = game_state, new_series) do
    %__MODULE__{game_state | series: new_series}
  end

  defp set_players_lock(%__MODULE__{} = game_state, new_players_lock) do
    %__MODULE__{game_state | players_lock: new_players_lock}
  end

  defp set_stuck_players(%__MODULE__{} = game_state, stuck_players) do
    %__MODULE__{game_state | stuck_players: stuck_players}
  end

  defp reset_stuck_players(%__MODULE__{} = game_state) do
    %__MODULE__{game_state | stuck_players: []}
  end

  defp set_players_scores(%__MODULE__{} = game_state, new_players_score) do
    %__MODULE__{game_state | players_scores: new_players_score}
  end

  defp set_last_play_score(%__MODULE__{} = game_state, new_last_play_score) do
    %__MODULE__{game_state | last_play_score: new_last_play_score}
  end

  # Round tracking setters (round_state removed - now using unified state)

  defp set_current_round(%__MODULE__{} = game_state, new_round) do
    %__MODULE__{game_state | current_round: new_round}
  end

  defp set_round_winners(%__MODULE__{} = game_state, new_winners) do
    %__MODULE__{game_state | round_winners: new_winners}
  end

  defp set_rounds_played(%__MODULE__{} = game_state, new_count) do
    %__MODULE__{game_state | rounds_played: new_count}
  end

  defp update_last_event(%__MODULE__{} = game_state) do
    %{game_state | last_event: DateTime.utc_now()}
  end

  #### Utility functions
  defp delete_all(l, e), do: l |> Enum.uniq() |> List.delete(e)
  defp add_uniq(l, e), do: Enum.uniq([e | l])
end
