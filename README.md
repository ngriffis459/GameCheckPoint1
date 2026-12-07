# Base Game Architecture

A reusable, secure base for Roblox pet simulators. Each game is a config
folder plus assets. The systems (saving, pets, hatching, purchases,
progression) are written once and shared.

## Development

1. Install the toolchain with [Rokit](https://github.com/rojo-rbx/rokit): `rokit install`
2. Install packages: `wally install` (ProfileStore)
3. Start syncing: `rojo serve`
4. In Roblox Studio, connect with the Rojo plugin.

To just open and play the place, see [docs/PLAYTEST.md](docs/PLAYTEST.md).
`bash scripts/build.sh` writes `build/Game.rbxlx`.

## Making a new simulator

1. Copy `src/shared/Games/Template` to `src/shared/Games/<YourGame>`.
2. Edit its rarities, pets, eggs, areas and monetization ids.
3. Point `src/shared/ActiveGame.luau` at the new folder.
4. Add the game's models under `ReplicatedStorage/Assets`.

The map is generated from the active game's areas, eggs and bosses by
`Server/Systems/World`, so a new game gets a playable layout for free. To use
a hand-built map, add `Workspace/Map` with the tags in `Shared/MapTags`.

## Structure

- `src/shared` → ReplicatedStorage/Shared: types, engine config, game content, pure utilities
- `src/shared/Games/<Game>` → one game's content (rarities, pets, eggs, areas, products)
- `src/server` → ServerScriptService/Server: authoritative systems (one module each in `Systems/`)
- `src/client` → StarterPlayerScripts/Client: UI, effects and input (one module each in `Controllers/`)

Only two scripts exist, `init.server.luau` and `init.client.luau`. Everything
else is a ModuleScript with `init()` and `start()`, started in two phases.

## Rules

- The server does every roll, purchase and currency change. The client only displays.
- Every remote is listed in `src/shared/Remotes.luau` and goes through `Net`.
- Odds are shown before any paid random item, and paid eggs are hidden where
  Roblox restricts them.

## Systems (server)

- `PlayerData`: ProfileStore session locking, autosave, migrations, batched replication. The only DataStore code.
- `Economy`: currencies (Coins, Gems, Void Shards, Trait Shards), area unlocks, rebirth, offline earnings, login streak, starter coins.
- `Buffs`: timed and permanent buffs from potions, passes, weather and more, stacked in one place.
- `Purchases`: idempotent receipts saved before confirming, game passes, paid-egg policy gate.
- `Pets`, `Hatching`, `Breakables`, `Onboarding`: the pet engine and core loop.
- `LiveEvents`: Area Weather, server shop, Giant Chest and the weekly Luck Storm, all from `Shared/Clock` so every server agrees.
- `WorldBoss`: a shared boss fight every 30 minutes (15 during the storm).
- `Quests` and `Season`: daily and weekly quests from server events, and the season pass with free and premium tracks.
- `Social`: friend and group luck, the Server Luck product, cross-server announcements.
- `Events` (bus) and `Net` (rate-limited remotes) sit beside the systems.

## Account safety

Read [docs/COMPLIANCE.md](docs/COMPLIANCE.md) before adding purchases,
rewards, text or assets. `scripts/compliance-check.sh` runs in CI and blocks
`loadstring`, `require(<asset id>)`, HttpService, unlisted asset ids,
committed model files and "free Robux" text.

## Checks

Before every push run `bash scripts/check.sh` (compliance, stylua, selene,
tests, rojo build: the same steps as CI). `bash scripts/install-hooks.sh`
makes git run it automatically on `git push`.


- Format: `stylua src tests`
- Lint: `selene src`
- Pure logic tests: `luau tests/pure.spec.luau`, `tests/balance.spec.luau`, `tests/clock.spec.luau`
