# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview
Crapetto3 is a real-time multiplayer implementation of the Ligretto card game built with Elixir/Phoenix LiveView. Players race to empty their "ligretto" pile by playing cards on shared central stacks in a fast-paced, competitive environment.

## Key Technologies
- **Backend**: Elixir/Phoenix LiveView
- **Frontend**: TailwindCSS, Phoenix LiveView (no separate JS framework)
- **Real-time**: Phoenix PubSub for multiplayer synchronization
- **Process Management**: OTP GenServers for game state management

## Development Commands

### Setup & Running
```bash
# Install dependencies and setup assets
mix setup

# Start development server
mix phx.server

# Start with IEx console for debugging
iex -S mix phx.server

# Run tests
mix test

# Run a specific test file
mix test test/path/to/test_file.exs

# Run a specific test
mix test test/path/to/test_file.exs:line_number
```

### Code Quality
```bash
# Format code according to Elixir standards
mix format

# Run static code analysis
mix credo

# Check for issues (lint equivalent)
mix credo --strict
```

### Assets
```bash
# Install frontend dependencies if missing
mix assets.setup

# Build assets for development
mix assets.build

# Build and minify assets for production
mix assets.deploy
```

## Core Architecture

### Game Process Architecture
The application uses a sophisticated OTP supervision tree to manage game instances:

- **Crapetto3.Application**: Root supervisor that starts core services
- **Crapetto3.GameSupervisor**: DynamicSupervisor managing individual game processes
- **Crapetto3.GameServer**: GenServer managing a single game instance with state delegation
- **Crapetto3.GameRegistry**: Registry for game process lookup by game_id
- **Phoenix.PubSub**: Real-time communication between players

Each game runs as an isolated GenServer process, automatically cleaned up after inactivity (20 minutes timeout, checked every minute).

### LiveView Architecture
The frontend uses Phoenix LiveView for real-time multiplayer interaction:

- **PlayerLive**: Individual player interface with card interactions and keyboard controls
- **GameLive**: Spectator interface for viewing games
- **HomeLive**: Game creation and joining interface
- **GameTable**: Shared component for game board rendering

### Game State Management
Game logic is centralized in core modules:

- **GameState**: Main game rules, card mechanics, and state transitions
- **Player**: Player data structure and operations
- **GameServer**: Process wrapper with delegation to GameState functions

### Key Patterns

**Process Communication**: Games communicate via PubSub broadcasts (`"game:#{game_id}"`) for real-time updates.

**State Delegation**: GameServer delegates game logic calls to GameState module using a delegated functions pattern.

**LiveView Events**: Player actions trigger LiveView events that call GameServer functions, which update state and broadcast changes.

**Keyboard Controls**: AZERTY layout mapping (A,Z,E,R,T + I,O,P) for fast card play during `:round_playing` state only.

## Game Flow & States
Games progress through these states: `:joining` → `:round_pending` → `:round_playing` → `:round_over` → `:over`

## URLs & Routes
- `/` - Home page (create game)
- `/game/:game_id` - Spectator view & Join game
- `/game/:game_id/:player_id` - Player interface
- `/dev/dashboard` - LiveDashboard (development only)

## Important Development Notes
- Games auto-expire after 1 hour of runtime or 20 minutes of inactivity
- Real-time updates use Phoenix PubSub, no separate WebSocket handling needed
- The game supports 2-4 players with different series slot counts based on player count
- don't run the server with `mix phx.server` as I do it myself
- no need to build tailwind assets, as it is done automatically when doing `mix phx.server`