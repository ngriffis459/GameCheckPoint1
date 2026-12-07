# Roadmap

Built around how Roblox ranks games now: first-session retention, 28-day
return, playing with friends, and spend. See the research notes in the
project files for sources.

## Step 1: Base repo (this PR)
Tooling, two-phase bootstrap, typed remotes, shared types, and a
config-driven Template game covering every system below.

## Step 2: Core systems
- Player data: session locking, autosave, versioned schema, receipt history
- Secure remotes: type checks and rate limits on every handler
- Currency, areas (cost grows by `areaCostGrowth`), rebirth, offline earnings, login streak
- Purchases: idempotent ProcessReceipt, game pass checks, PolicyService gate for paid eggs

## Step 3: Pet engine
- Server-side hatching: 1x, Triple, Auto, Fast; luck stack from buffs, capped
- Shiny, Golden-on-hatch and Huge rolls; pity meter per egg
- Crafting (5 to Golden, 5 Golden to Rainbow), equip, levels, Pet Index set rewards
- First 5 minutes: starter coins, guaranteed Rare by hatch 3 and Epic by 15, first area by ~minute 5
- Party Egg (3+ players) and weather-only eggs

## Step 4: Live and social systems, UI, effects
- Area Weather rotation, server shop restocks, weekly Luck Storm event
- Friend luck, group bonus, Server Luck product, cross-server announcements (MessagingService)
- Leaderboards (weekly and all-time)
- UI kit and the shared rarity effects module, scaled by distance
- Security and performance review pass

## Step 5: Simulator #1
Theme, full roster, Meshy models for key pets, thumbnail and icon.

## Later
Trading (after inventory is proven dupe-safe), subscription, limited event pets.

## Content cadence
Weekly drop (egg, weather or event pet) and monthly area, all config + models.
