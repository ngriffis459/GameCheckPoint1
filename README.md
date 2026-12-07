# Base Game Architecture

A reusable, secure base for Roblox pet simulators. Each game is a config
folder plus assets. The systems (saving, pets, hatching, purchases,
progression) are written once and shared.

## Development

1. Install the toolchain with [Rokit](https://github.com/rojo-rbx/rokit): `rokit install`
2. Install packages: `wally install`
3. Start syncing: `rojo serve`
4. In Roblox Studio, connect with the Rojo plugin.

## Making a new simulator

1. Copy `src/shared/Games/Template` to `src/shared/Games/<YourGame>`.
2. Edit its rarities, pets, eggs, areas and monetization ids.
3. Point `src/shared/ActiveGame.luau` at the new folder.
4. Add the game's models under `ReplicatedStorage/Assets`.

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

## Checks

- Format: `stylua src`
- Lint: `selene src`
