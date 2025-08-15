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
- **Shared stacks**: Central area where all players play cards (12 stacks total)
- **Winning**: First to empty ligretto pile wins the round, score based on cards played vs cards remaining

### Key Features Implemented:
- Real-time multiplayer (3-4 players)
- Game states: pending → running → hold/finished → over → overall_over
- Player locking mechanism (prevents too-fast play)
- Card shuffling when all players get stuck
- Scoring system (goal: reach 100 points across multiple rounds)
- LiveView interface with player and spectator modes
- Invitation links for joining games

## Project Structure

```
├── lib/crapetto3/          # Core game logic
│   ├── game.ex            # Main game state & rules
│   ├── game_server.ex     # GenServer for individual games  
│   ├── game_supervisor.ex # Supervises game servers
│   ├── game_state.ex      # Old state file (being refactored)
│   └── player.ex          # Player data structure
├── lib/crapetto3_web/     # Phoenix web interface
│   └── live/
│       ├── game_live.ex   # Game interface (player/spectator modes)
│       └── home_live.ex   # Home page for creating/joining games
└── assets/                # Frontend assets (TailwindCSS)
```

## Current Status

The project is **partially complete**:
- ✅ Core game mechanics implemented
- ✅ Basic multiplayer functionality  
- ✅ Player joining and game state management
- ✅ LiveView interface with game controls
- ❌ **Missing**: Actual card playing interface - no UI for moving cards between stacks
- ❌ **Missing**: Real gameplay actions beyond start/stop/pause

The foundation is solid but **the actual card game interface is not implemented yet** - it's currently just a lobby system with game state management.

## Getting Started

To start your Phoenix server:

  * Run `mix setup` to install and setup dependencies
  * Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

Ready to run in production? Please [check our deployment guides](https://hexdocs.pm/phoenix/deployment.html).

## Learn more

  * Official website: https://www.phoenixframework.org/
  * Guides: https://hexdocs.pm/phoenix/overview.html
  * Docs: https://hexdocs.pm/phoenix
  * Forum: https://elixirforum.com/c/phoenix-forum
  * Source: https://github.com/phoenixframework/phoenix
