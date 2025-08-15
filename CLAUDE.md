# Crapetto3 - Claude Context

## Project Overview
Crapetto3 is a digital implementation of the Ligretto card game built with Elixir/Phoenix LiveView. It's a real-time multiplayer card game where players race to empty their "ligretto" pile by playing cards on shared central stacks.

## Key Technologies
- **Backend**: Elixir/Phoenix LiveView
- **Frontend**: TailwindCSS, Phoenix LiveView (no separate JS framework)
- **Real-time**: Phoenix PubSub for multiplayer synchronization
- **Process Management**: OTP GenServers for game state management

## Project Structure
```
├── lib/crapetto3/          # Core game logic
│   ├── game.ex            # Main game state & rules (primary file)
│   ├── game_server.ex     # GenServer for individual games  
│   ├── game_supervisor.ex # Supervises game servers
│   ├── player.ex          # Player data structure
│   └── game_state.ex      # Legacy file (being phased out)
├── lib/crapetto3_web/     # Phoenix web interface
│   ├── live/
│   │   ├── game_live.ex   # Game interface (player/spectator modes)
│   │   └── home_live.ex   # Home page for creating/joining games
│   └── router.ex          # Route definitions
├── config/                # Environment configuration
└── assets/                # Frontend assets (TailwindCSS)
```

## Development Commands

### Setup & Running
```bash
# Install dependencies
mix setup

# Start development server
mix phx.server

# Start with IEx console
iex -S mix phx.server

# Run tests
mix test
```

### Code Quality
```bash
# Format code
mix format

# Check for issues
mix credo
```

## Current Development Status

### ✅ Implemented
- Core game mechanics and rules in `lib/crapetto3/game.ex`
- Player management system
- Game state management (pending/running/hold/finished/over/overall_over)
- Real-time multiplayer lobby
- Player vs spectator modes
- Invitation system
- Basic LiveView interface

### ❌ Missing (Next Steps)
- **Critical**: Actual card playing UI - players can't interact with cards yet
- Game board visualization showing:
  - Player's ligretto pile, hand deck, displayed cards, series slots
  - Shared central stacks (12 stacks)
  - Card drag & drop or click-to-play mechanics
- Real gameplay event handlers in GameLive
- Card movement animations
- Game end conditions and scoring display

## Key Files to Understand

1. **`lib/crapetto3/game.ex`** - The heart of the game logic
   - Contains all game rules and card mechanics
   - Functions like `play_ligretto/2`, `play_serie/3`, `play_displayed/2`
   - Game state transitions and scoring

2. **`lib/crapetto3_web/live/game_live.ex`** - Main game interface
   - Currently only handles lobby functions (join/start/stop/pause)
   - Missing: card play event handlers

3. **`lib/crapetto3/game_server.ex`** - Game process management
   - GenServer handling individual game instances
   - PubSub notifications for real-time updates

## Game Rules Summary
- Each player: 40 cards (4 colors × 10 numbers)
- Goal: Empty the 10-card "ligretto" pile first
- Card areas per player:
  - Ligretto pile (face down, goal to empty)
  - Hand deck (face down)
  - Displayed cards (up to 3 from hand)
  - Series slots (3-5 depending on player count)
- Shared stacks: 12 central stacks where all players play
- Cards must be played in ascending order by color on stacks
- Scoring: +1 per card played, -2 per card left in ligretto

## Development Notes
- The game logic is complete but UI is just a lobby
- Uses Phoenix LiveView for real-time updates (no separate WebSocket handling needed)
- Player locking mechanism prevents too-rapid card plays
- Supports 3-4 players (2-player variant rules exist but not implemented)
- Multiple rounds until someone reaches 100 points

## Helpful Context
- This is a French project (comments and UI in French)
- "Crapette" is the French name for similar solitaire games
- "Ligretto" is the commercial name of this specific fast-paced variant