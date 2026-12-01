
# Round Management System

A modular round management framework built using Roblox.

## Features

- Automated intermissions
- Minimum player requirements
- Random map selection
- Dynamic player spawning
- Round timers
- Player elimination tracking
- Winner detection
- Automatic map cleanup

## Architecture

```text
round-system/
├── README.md
└── src/
    ├── Server/
    │   ├── RoundManager.luau
    │   └── Bootstrap.server.luau
    └── Shared/
        └── RoundConfig.luau
```

## Installation

1. Place RoundManager in ServerScriptService.
2. Place Bootstrap in ServerScriptService.
3. Place RoundConfig in ReplicatedStorage/Shared.
4. Create a Maps folder in ServerStorage.
5. Add map Models with SpawnPoints folders.
6. Create LobbySpawn in Workspace.

## Testing

Use Roblox Studio's Start Server feature
to test with multiple clients.

## Development Status

Version: 1.0.0
Status: Initial implementation

## Author

Microwaves
