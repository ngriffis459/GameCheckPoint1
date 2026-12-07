# Open, publish and playtest

Two ways in. Path A needs only Roblox Studio. Path B is for editing code with
live sync.

## Before anything: keep the account safe

- Turn on 2-step verification for your Roblox account.
- Don't insert Toolbox models, plugins or scripts into this place, and don't
  paste scripts other people send you. Everything the game needs is in this
  repo. (Free models are the most common way games get backdoors.)
- Keep the game **Private** until every box in [COMPLIANCE.md](COMPLIANCE.md)
  is checked.

## Path A: open the built place (5 minutes)

1. Install [Roblox Studio](https://create.roblox.com/) and sign in.
2. Get `Game.rbxlx`, either the copy attached in the project thread or one you
   build yourself (Path B, step 3).
3. Double-click `Game.rbxlx` (or Studio > File > Open from File).
4. Press **Play** (F5). The map is built when the server starts, so it only
   appears in Play mode, not in Edit mode. You should see:
   - a green Meadow with two egg stands, a Traveling Shop, three leaderboard
     boards and a boss arena
   - a yellow gate to Crystal Caves, then Volcano, Sky Kingdom and The Void
   - Output window: `[World] built placeholder map: 5 areas, 4 eggs`,
     `[Base] server started`, `[Base] client started`
5. Press **Stop** (Shift+F5).

Gates are walk-through and eggs don't hatch yet: coins, gates, hatching and
purchases arrive with the core systems PR. This place is the stage they plug
into.

## Path B: build and live-sync from source

1. Install [Rokit](https://github.com/rojo-rbx/rokit/releases) (the toolchain
   manager), then in the repo folder run:
   ```
   rokit install
   ```
   This installs the exact Rojo, Wally, Selene and StyLua versions in
   `rokit.toml`.
2. Install the Rojo Studio plugin the safe way:
   ```
   rojo plugin install
   ```
   (Not from the Toolbox; copies there can be fakes.)
3. Build a place file:
   ```
   bash scripts/build.sh
   ```
   This runs the compliance check, installs packages if any, and writes
   `build/Game.rbxlx`. On Windows run it from Git Bash, or run the two
   commands by hand: `wally install` then
   `rojo build default.project.json -o build/Game.rbxlx`.
4. For live editing: open `build/Game.rbxlx` in Studio, run `rojo serve` in
   the repo folder, then in Studio click **Plugins > Rojo > Connect**. Code
   edits now sync into Studio as you save.

## Publish privately

1. In Studio: **File > Publish to Roblox As... > Create new game**. Name it
   something generic (no other game's or brand's name). New games start
   **Private**: only you can join. Leave it that way.
2. **Home > Game Settings**:
   - Security: **Enable Studio Access to API Services: on** (player data
     needs DataStores, once the core systems land). **Allow HTTP Requests:
     off.** **Allow Third Party Sales: off.** **Allow Third Party Teleports:
     off.**
   - Permissions: Private.
3. After the first publish, use **File > Publish to Roblox** (Alt+P) to push
   updates.

Private testing needs no fee, review or questionnaire.

## Test

- **Solo:** Play (F5) in Studio.
- **Multiplayer:** Test tab > Clients and Servers > 3 players > Start. Needed
  for the Party Egg (3+ players) and shared boss fights.
- **On real servers:** open the game page on roblox.com while signed in and
  press Play. Only you (and anyone you add under Permissions) can join.
- **Test purchases:** purchases made in Studio are free test purchases and
  never charge Robux. Don't test with real Robux.

## Going public later

Not yet. When the core systems and odds UI land, work through
[COMPLIANCE.md](COMPLIANCE.md) section by section, fill in the Content Ratings
Questionnaire (Creator Dashboard > your game > Publish settings), and only
then switch to Public.
