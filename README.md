# Crapetto3

A digital implementation of the **Ligretto** card game, built as a real-time multiplayer web application using **Elixir/Phoenix LiveView**.

## What is Ligretto?

**Ligretto** is a fast-paced card game where 2-4 players try to get rid of their "ligretto" pile (a stack of 10 cards) as quickly as possible by playing cards on shared central stacks.

### Game Mechanics:
- Each player has 40 colored cards (red, blue, green, yellow) numbered 1-10
- Players have 4 card areas:
  - **Ligretto pile**: 10 cards face down (goal is to empty this)
  - **Hand deck**: remaining cards face down  
  - **Displayed cards**: up to 3 cards flipped from hand deck
  - **Series slots**: 3-5 individual card slots (depends on player count)
- **Shared stacks**: Central area where all players play cards (16 stacks total)
- **Winning**: First to empty ligretto pile wins the round, score based on cards played vs cards remaining

## Project Structure

```
├── lib/crapetto3/         # Core game logic
│   ├── game.ex            # Main game state & rules
│   ├── game_server.ex     # GenServer for individual games  
│   ├── game_supervisor.ex # Supervises game servers
│   ├── game_state.ex      # Handle the game rules and mechanics
│   └── player.ex          # Player data structure
├── lib/crapetto3_web/     # Phoenix web interface
│   ├── live/
│   │   ├── player_live.ex # Player game interface with card interactions
│   │   ├── game_live.ex   # Spectator game interface
│   │   └── home_live.ex   # Home page for creating/joining games
│   └── components/
│       └── game_table.ex  # Game UI components (cards, board, scores)
└── assets/                # Frontend assets (TailwindCSS)
```

## Current Status

The project is **fully functional and playable**! 🎉

### ✅ Complete Features:
- **Complete game interface** with interactive cards
- **Mouse and keyboard controls** for playing cards
- **Multiplayer lobby** with invitation links
- **Complete round management** with scores and history
- **Real-time display** of other players' actions
- **Blocking system** and automatic card shuffling
- **Responsive interface** adapted to different screen sizes

### 🎮 How to Play:

#### 1. Creating and Joining a Game:

**For the host:**
1. Go to [`localhost:4000`](http://localhost:4000)
2. Click "Create new game"
3. Enter your username
4. Click the "Invitation link" button to copy the URL
5. Share this link with your friends (2-3 other players)
6. Wait for all players to join
7. Click "Start game" when everyone is ready

**To join a game:**
1. Click on the invitation link you received
2. Enter your username (must be unique)
3. Wait for the host to start the game

#### 2. Game Controls:

**Keyboard Controls (recommended for speed):**
- `A, Z, E, R, T`: Play from series slots 1-5
- `I`: Play from Ligretto pile
- `O`: Play displayed card
- `P`: Turn over 3 cards (show_three)

**Mouse Controls:**
Click directly on playable cards

### 🚀 Ready for Production:
The application is now a complete and playable implementation of Ligretto!

## Installation and Setup

To start your Phoenix server:

  * Run `mix setup` to install and setup dependencies
  * Start the application with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

## Technologies Used

- **Elixir/Phoenix LiveView**: Real-time backend
- **TailwindCSS**: Responsive user interface
- **Phoenix PubSub**: Multiplayer synchronization
- **OTP GenServers**: Game state management

## Deployment

Ready for production! Check the [Phoenix deployment guides](https://hexdocs.pm/phoenix/deployment.html).

## Learn More

  * Official Phoenix website: https://www.phoenixframework.org/
  * Documentation: https://hexdocs.pm/phoenix
  * Forum: https://elixirforum.com/c/phoenix-forum
