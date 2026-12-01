# Round Management System

A modular, server-side round management framework developed using Roblox.

## Overview

This project is a reusable round management system designed for multiplayer Roblox experiences.

It handles the core gameplay loop, including player requirements, intermissions, map selection, player spawning, round timers, and win conditions.

## Features

- Configurable minimum player requirements
- Automated intermission system
- Random map selection
- Dynamic player spawning
- Server-side round management
- Player elimination tracking
- Automatic round completion
- Map cleanup
  

## Configuration

The system supports configurable settings, including:

- Minimum players
- Intermission duration
- Round duration
- Map folder
- Lobby spawn location

## Installation

1. Place the RoundManager ModuleScript inside ServerScriptService.
2. Place the Bootstrap Script inside ServerScriptService.
3. Place RoundConfig inside ReplicatedStorage/Shared.
4. Create a Maps folder inside ServerStorage.
5. Add map models containing a SpawnPoints folder.
6. Create a LobbySpawn part inside Workspace.

## Testing

Verify:
- Player requirements
- Intermission transitions
- Map selection
- Player spawning
- Elimination handling
- Round completion
- Map cleanup

## Screenshots

Screenshots and gameplay demonstrations will be added here.

## Development Status

Initial Implementation, no extra work done.

**Microwaves** | 
Roblox Developer | Luau Scripting
