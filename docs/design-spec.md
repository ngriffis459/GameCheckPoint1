# Game Design Spec: Pet Simulator Framework

Version 1 (2026-12-07). The build-ready instruction set for every system in
this framework. Each section has: **purpose**, **config shape** (paste into
`src/shared/Types.luau`), **default numbers** (for `Games/Template`), **server
rules**, and **acceptance criteria** (what "done" means).

Content is always config. A new game, area, egg, weather, boss or quest must
never need new system code.

## 0. Ground rules (apply to every system)

### Why these priorities
Roblox's Recommended For You ranking (updated June 2026) uses per-user
averages of: first-session play-through and bounce rate (most important),
retention over D1, D2-7 and D8-28, playtime and play days, intentional
co-play with friends, and spend days / Robux per user. Look-alike games get
less reach, and misleading thumbnails hurt through bounces. So the priority
order is: **first 5 minutes > reasons to return > playing with friends >
spend**.

Sources: [Roblox discovery update](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox),
[Discovery FAQ](https://create.roblox.com/docs/discovery-faq).

### Engineering rules
- Server does every roll, damage tick, reward and currency change. Clients
  send *intent only* (e.g. "target breakable 42", "hatch egg X ×3").
- Every remote handler: type-check every argument, rate-limit per player,
  check distance/area unlock where relevant, and fail silently on bad input.
- All shared timers (weather, boss, shop, events, quest resets) derive from
  `os.time()` (UTC) and a deterministic seed, so **every server agrees**
  without cross-server messaging. Seed = `hash(gameId, systemId, slotIndex)`.
- Every random reward with Robux in its path checks
  `PolicyService:GetPolicyInfoForPlayerAsync().ArePaidRandomItemsRestricted`
  and shows odds before purchase.
- Log key events with `AnalyticsService` (see section 17) from day one.
- Profile schema changes bump `PROFILE_VERSION` and add a migration.

### Currencies
| Currency | Earned from | Spent on | Robux? |
|---|---|---|---|
| Coins (per game name) | Breakables, offline earnings | Eggs, areas, rebirth | Small packs only, scaled to current area |
| Gems | Quests, chests, World Boss, Index | Potions in server shop, trait rerolls, Void Forge | Yes (packs) |
| Void Shards | World Boss, Void-area breakables, recycling Mythic+ | Void Forge | No |
| Trait Shards | Recycling pets, quests, boss | Trait rerolls | Yes (small pack) |

```luau
export type CurrencyId = "Coins" | "Gems" | "VoidShards" | "TraitShards"
```
Profile: replace `coins: number` with `currencies: { [CurrencyId]: number }`
(migration: `currencies.Coins = old.coins`).

---

## 1. First 5 minutes (onboarding)

**Purpose:** maximize first-session play-through, the #1 ranking signal.

**Target timeline (new player, no purchases):**
| Time | Beat |
|---|---|
| 0:00-0:10 | Spawn facing the first egg; arrow + one line of text. No menus, no popups. |
| 0:10-0:30 | First hatch (starter coins cover it). Big reveal animation. |
| 0:30-1:30 | Pet auto-equips and breaks coin piles. Prompt: "Tap a crystal to focus your pets." |
| ~1:00 | Hatch 3 is a guaranteed Rare (`guaranteedRareByHatch = 3`). |
| 2:00-3:00 | First daily quest card appears (one quest: "Hatch 10 eggs"). |
| 3:00-5:00 | Guaranteed Epic by hatch 15; first area door affordable; door opens with a short cutscene. |
| 5:00-8:00 | World Boss countdown visible in HUD; weather banner explains itself the first time it changes. |
| 10:00 | Starter pack offer, once (`starterPackDelaySeconds = 600`). Never earlier. |

**Rules:**
- No purchase prompt of any kind before 10 minutes, except a player tapping
  a shop button themselves.
- Tutorial steps are a config list so each game can reword them.

```luau
export type OnboardingStep = {
	id: string,
	text: string,
	completeOn: "Hatch" | "FocusBreakable" | "EquipPet" | "UnlockArea" | "ClaimQuest",
	count: number?,
}
-- add to OnboardingConfig:
--   steps: { OnboardingStep },
--   firstAreaTargetSeconds: number, -- balance target, used by the balance test (300)
```

**Acceptance criteria:**
- A fresh profile can hatch within 30 s of spawning with no UI interaction besides the egg.
- Hatch 3 is Rare-or-better and hatch 15 is Epic-or-better on 100% of fresh profiles (unit test the roll with forced RNG).
- With the Template config and 3 equipped starter-tier pets, the balance test (section 16) reaches area 2's unlock cost in 4-6 minutes.
- `AnalyticsService:LogOnboardingFunnelStepEvent` fires for every step.

---

## 2. Core earning loop: breakables

**Purpose:** pets break things to earn coins. This is the moment-to-moment loop.

**Breakable kinds:**
| Kind | HP (×area scale) | Reward | Spawn share | Notes |
|---|---|---|---|---|
| CoinPile | 1× | Coins 1× | 70% | Filler, breaks fast |
| Crystal | 4× | Coins 5×, small Gem chance | 25% | Bonus with Miner trait |
| Chest | 25× | Coins 30×, Gems, 5% potion | 5% | Gold beam visible from distance |
| GiantChest | 400× | Coins 500×, Gems, guaranteed potion | 1 per area every 10 min | Server-wide in area, announced 30 s before, everyone who hits it gets the full reward |

The Giant Chest is the social moment: everyone in the area swarms it, which
counts as co-play.

```luau
export type BreakableKind = "CoinPile" | "Crystal" | "Chest" | "GiantChest"

export type BreakableDef = {
	kind: BreakableKind,
	hpMultiplier: number,
	coinMultiplier: number,
	gemChance: number, -- 0-1
	gems: number?,
	potionTable: { { buffId: string, weight: number } }?,
	spawnWeight: number, -- 0 for timed kinds
	respawnSeconds: number?, -- GiantChest: 600
	modelName: string,
}

-- add to AreaDef:
--   baseHp: number,        -- CoinPile HP in this area
--   baseCoins: number,     -- CoinPile reward in this area
--   maxBreakables: number, -- alive at once per area (60)
--   spawnZones: { string }, -- CollectionService tags or part names
```

**Pet damage:**
```
petPower = basePower × variantMult × (shiny ? shinyMultiplier : 1) × (huge ? hugeMultiplier : 1)
           × (1 + 0.05 × (level - 1)) × traitMult(kind)
playerDps = Σ equipped petPower × rebirthTreeDamage × buffs.damage
```
Pets attack every 0.5 s (server tick). One pet hits one breakable at a time.

**Rules:**
- Server owns breakable state (id, kind, hp, area). Clients get spawn/despawn/hp events, batched per 0.2 s.
- Client remote `FocusBreakable(id: number)`: valid if it exists, its area is unlocked, and it's within 60 studs of the character. Rate limit 10/s.
- With no focus, pets auto-target the nearest breakable within 40 studs of the player.
- Rewards go to every player whose pets damaged it, split by damage share, except GiantChest (full reward to each contributor with ≥1% damage).
- Coin pickup is automatic (no physical drops to collect server-side; client can show visual orbs).

**Default area numbers (Template):**
| Area | unlockCost | baseHp | baseCoins |
|---|---|---|---|
| Meadow | 0 | 10 | 5 |
| CrystalCaves | 5,000 | 600 | 120 |
| Volcano | 250,000 | 40,000 | 4,000 |
| SkyKingdom | 20,000,000 | 3,000,000 | 200,000 |
| TheVoid | 2,500,000,000 | 250,000,000 | 15,000,000 |

(First-pass guesses. The balance test in section 16 is the source of truth and should adjust these.)

**Acceptance criteria:**
- 60 breakables per area, 20 players, no more than 2 KB/s per client of breakable traffic (measure in Studio Network stats).
- Exploit test: firing `FocusBreakable` for a far or locked breakable does nothing; firing it 100×/s is throttled.
- Coin total only changes on the server; client-forged currency values are ignored.

---

## 3. Hatching and the pet engine

Mostly specified by the existing config (`EggDef`, `PetSystemConfig`). Additions:

**Roll order per hatch (server):**
1. Pick entry by weight, applying luck: for entries whose rarity is `luckAffected`, `weight × min(luckMultiplier, maxLuckMultiplier)`.
2. Pity: if the meter for this egg is full, re-roll restricted to `guarantee` tier or better, then reset.
3. Onboarding guarantees (section 1) override 1-2 for fresh profiles.
4. Golden-on-hatch: 1 in `goldenOnHatchChance / goldenChanceMult`.
5. Shiny: 1 in `shinyChance / shinyChanceMult` (independent).
6. Huge: if pet `canBeHuge` and egg `hugeChance > 0`: 1 in `hugeChance / hugeChanceMult`.
7. Trait roll (section 4).
8. Serial number if rarity is `serialized` (section 12).

`luckMultiplier = 1 + Σ buff.luck` (potions, weather, friends, group, index, passes, events, mastery, rebirth tree).

**Hatch modes:** 1× free, 3× with TripleHatch pass, Auto (repeats while standing at the egg, with AutoHatch pass), Fast (FastHatch halves the animation time, server cooldown halves too). Base server cooldown 1.5 s per open.

**Acceptance criteria:**
- 1,000,000 simulated rolls of MeadowEgg land within ±2% of the displayed odds (no luck).
- Odds UI is generated from the same function the server rolls with (no duplicated math).
- Storage full blocks hatching with a clear message, never deletes pets.

---

## 4. Pet traits

**Purpose:** a second axis of chase on top of rarity and variant, so a Legendary with a great trait can beat a Mythic with none. Keeps older pets relevant.

**Roll:** each hatch has a 1 in 8 chance of a trait. Then weighted pick:

| Trait | Weight | Effect | Notes |
|---|---|---|---|
| Swift | 30 | +25% attack speed | |
| Greedy | 25 | +20% coins from this pet's hits | |
| Miner | 20 | +50% damage vs Crystals | |
| Titan | 12 | +60% World Boss damage | |
| Treasure | 8 | +100% Chest gem drop from this pet's breaks | |
| Lucky | 4 | +3% luck (stacks across pets, cap +15%) | |
| Midas | 0.8 | +25% Golden-on-hatch chance (cap +50%) | |
| Voidtouched | 0.2 | ×2 power, Void-area eggs only | Announced cross-server |

```luau
export type TraitId = string
export type TraitDef = {
	id: TraitId,
	displayName: string,
	weight: number,
	effect: {
		power: number?, attackSpeed: number?, coins: number?,
		damageVs: { [BreakableKind]: number }?, bossDamage: number?,
		gemDrop: number?, luck: number?, goldenChance: number?,
	},
	stackCap: number?, -- for player-wide effects like luck
	onlyFromAreas: { string }?,
	announce: boolean,
}
-- add to GameConfig: traits: { TraitDef }, traitChance: number (8 = 1 in 8)
-- add to OwnedPet: trait: TraitId?
```

**Reroll:** 25 Trait Shards (first reroll on a pet) doubling per reroll on the same pet, cap 400. A dev product "Trait Shards ×100" ~49 R$.

**Acceptance criteria:**
- Trait shows as an icon in inventory and on hover/tap.
- "Equip Best" considers traits (sort by effective power in the player's current area).
- Player-wide effects respect `stackCap`.

---

## 5. Egg mastery

**Purpose:** long-term reward for hatching the same egg; makes "my egg" feel personal. Feeds D8-28.

| Level | Hatches of this egg | Reward on this egg |
|---|---|---|
| 1 | 100 | +5% luck |
| 2 | 1,000 | +10% luck, +10% hatch speed |
| 3 | 10,000 | +15% luck, egg cosmetic skin |
| 4 | 100,000 | +20% luck, ×1.25 shiny chance, title "<Egg> Master" |

```luau
export type MasteryLevel = { hatches: number, luck: number, hatchSpeed: number?, shinyChance: number?, title: string? }
-- add to GameConfig: eggMastery: { MasteryLevel }
-- add to profile: eggHatches: { [eggId]: number }
```

**Acceptance criteria:** mastery progress bar shows on the egg billboard; bonuses apply only to that egg; a mastery level-up plays a short effect and is logged.

---

## 6. Variants, crafting and the Void Forge

Existing: Golden (5 Normal), Rainbow (5 Golden). Add the endgame layer:

**Voidborn variant (Void Forge, in The Void area):**
- Recipe: 3 Rainbow copies of the same pet + Void Shards + Coins. Voidborn multiplier ×6 (Rainbow is ×3).
- Shard cost by rarity: Legendary 50, Mythic 200, Secret 1,000, Celestial 4,000, Void 15,000.
- Success is guaranteed (no random failure; paid randomness rules stay simple).

**Recycling (also at the Forge):** turn unwanted pets into shards.
- Mythic and above give Void Shards (Mythic 10, Secret 60, Celestial 300, Void 1,200; ×2 if Shiny).
- Every pet gives Trait Shards (1 per rarity order, ×3 if it had a trait).
- Huge pets and serialized pets need a second confirm.

```luau
export type VariantId = "Normal" | "Golden" | "Rainbow" | "Voidborn"
-- VariantDef gains: shardCost: { [RarityId]: number }?, coinCost: number?, requiresAreaId: string?
export type RecycleConfig = { voidShards: { [RarityId]: number }, shinyMult: number, traitShardsPerOrder: number, traitedMult: number }
```

**Acceptance criteria:** crafting is one atomic profile update (no partial loss on failure); locked/equipped pets can't be consumed; a pet "lock" toggle exists and is respected everywhere.

---

## 7. Live timers: weather, server shop, Giant Chest, World Boss, weekly event

All timers are deterministic from UTC time (section 0), so every server shows the same weather and boss at the same moment. That makes "Void Rift is up!" shareable.

### 7a. Area Weather
Existing config. Rule: slot length = weather duration; slot index = `floor(os.time() / slotSeconds)` per area; pick with seeded RNG. First time a player sees each weather, show a one-line explanation.

### 7b. Server shop
Existing config. Restock every 420 s on the UTC clock. Rare stock (RiftEgg) should land about once per hour across all slots. Quantity is per player.

### 7c. World Boss (every 30 minutes)
**Purpose:** a guaranteed appointment twice an hour, the strongest co-play and return hook.

- Spawns at :00 and :30 UTC in the Boss Arena (one per game, reachable from every area by a portal). HUD countdown always visible; 2-minute warning popup.
- Boss pool rotates per slot from config; each boss belongs to an area tier and its HP scales with the server's highest-unlocked area among participants.
- `hp = boss.baseHp × areaScale × (1 + 0.6 × (participants - 1))`, so more players means more HP but faster kills overall.
- Fight lasts up to 4 minutes. Simple telegraphed mechanics: ground slam circles (players dodge; getting hit stuns your pets 3 s), add waves that must be broken.
- **Rewards** to every participant with ≥1% damage or ≥45 s in the arena: Gems, Void Shards (Void-tier boss), Trait Shards, plus a roll on the boss table: boss-exclusive pet (Mythic 1 in 40, Huge version 1 in 4,000). Top 3 damage get ×1.5 Gems and a server shout-out.
- If the boss isn't killed: participants still get 30% of base rewards (never feel punished).

```luau
export type BossDef = {
	id: string, displayName: string, modelName: string,
	baseHp: number, tierAreaId: string,
	attacks: { { id: string, cooldown: number, radius: number, stunSeconds: number } },
	rewards: { gems: number, voidShards: number?, traitShards: number },
	drops: { { petId: string, chance: number, huge: boolean? } }, -- chance = 1 in N
}
export type WorldBossConfig = {
	intervalSeconds: number, -- 1800
	warnSeconds: number, -- 120
	maxFightSeconds: number, -- 240
	participationMinDamageShare: number, -- 0.01
	participationMinSeconds: number, -- 45
	hpPerExtraPlayer: number, -- 0.6
	failRewardShare: number, -- 0.3
	bosses: { BossDef },
}
```

### 7d. Weekly Luck Storm
Existing config (Saturday 17:00 UTC, 2 h). Add: the Giant Chest respawns every 3 minutes during the storm, and the World Boss runs every 15 minutes.

**Acceptance criteria (all timers):** two Studio servers started minutes apart show identical weather, shop stock and boss countdown; a timer survives server start mid-slot (joins the current slot with correct time remaining).

---

## 8. Quests (daily and weekly)

**Purpose:** a short daily to-do list; the main source of season XP and gems. Gives a reason to open the game each day without making it a chore.

- Daily: 3 quests, reset 00:00 UTC. Weekly: 5 quests, reset Monday 00:00 UTC.
- Picked per player from a weighted pool, scaled to the player's highest area (e.g. "Hatch 50 eggs in Volcano").
- Daily set should take 15-25 minutes of normal play. Never require Robux.
- One free reroll per day.
- Completing all 3 dailies gives a bonus chest (Gems + a Luck Potion).

| Quest type | Example daily count | Weekly count |
|---|---|---|
| HatchEggs | 50 | 1,000 |
| BreakBreakables (kind optional) | 300 | 5,000 |
| BreakGiantChest | 1 | 10 |
| DealBossDamage / JoinBoss | 1 boss | 8 bosses |
| CraftVariant | 1 Golden | 3 Rainbow |
| PlayWithFriend (minutes in a server with a friend) | 10 | 60 |
| EarnCoins | area-scaled | area-scaled |
| HatchDuringWeather | 10 | 100 |

```luau
export type QuestType = "HatchEggs" | "BreakBreakables" | "BreakGiantChest" | "JoinBoss"
	| "CraftVariant" | "PlayWithFriend" | "EarnCoins" | "HatchDuringWeather"
export type QuestDef = {
	id: string, type: QuestType, weight: number,
	countByArea: { [string]: number }, -- areaId -> target
	filter: { kind: BreakableKind?, variant: VariantId?, weatherId: string? }?,
	rewards: { gems: number, seasonXp: number, buffId: string? },
}
export type QuestConfig = {
	dailyCount: number, weeklyCount: number,
	daily: { QuestDef }, weekly: { QuestDef },
	dailyCompletionBonus: { gems: number, buffId: string? },
	freeRerollsPerDay: number,
}
-- profile: quests = { daily = { id, progress, claimed }[], weekly = ..., dailySeed, weeklySeed, rerollsUsed }
```

**Acceptance criteria:** progress updates from server events only (one quest-progress module listens to a shared Signal bus: `PetHatched`, `BreakableBroken`, `BossDamaged`, etc.); a quest can't be claimed twice; resets happen correctly for players online across midnight.

---

## 9. Season pass (~399 R$)

**Purpose:** a predictable monthly-ish purchase that rewards *returning*, not grinding. Strong D8-28 signal.

- Season length 6 weeks, 40 tiers, 1,000 XP per tier.
- XP sources: dailies (~150 each, 450/day + 150 bonus), weeklies (~1,000 each), World Boss participation (50, cap 10/day), Giant Chest (25, cap 10/day).
- Tuning target: a player doing dailies 5 days/week plus weeklies finishes tier 40 in ~5 weeks. Free players get to ~tier 40 on the free track too (free track is never empty).
- Free track: Gems, potions, Trait Shards, one Epic pet, a title.
- Premium track (399 R$ game-pass-like dev product, per season): an exclusive season pet at tier 1 (instant value), more potions, Gems, a season-exclusive egg skin, and at tier 40 the **Huge season pet** (deterministic, not random). Premium buyer also gets +10% season XP.
- Tier skip product: 1 tier for 49 R$, 10 tiers for 399 R$.
- Season pets are never sold again after the season (later trade value).

```luau
export type SeasonReward = { gems: number?, buffId: string?, petId: string?, huge: boolean?, traitShards: number?, title: string?, eggSkin: string? }
export type SeasonDef = {
	id: string, displayName: string,
	startsAt: number, endsAt: number, -- UTC
	xpPerTier: number, tiers: number,
	free: { [number]: SeasonReward }, premium: { [number]: SeasonReward },
	premiumProduct: string, tierSkipProducts: { string },
	premiumXpBonus: number,
	xpSources: { daily: number, dailyBonus: number, weekly: number, boss: number, bossDailyCap: number, giantChest: number, giantChestDailyCap: number },
}
-- profile: season = { id, xp, premium, claimedFree: {number}, claimedPremium: {number} }
```

**Acceptance criteria:** premium purchase is idempotent (ProcessReceipt); buying premium mid-season unlocks all already-reached premium tiers; the season ends cleanly with unclaimed rewards auto-granted on next join.

---

## 10. Rebirth and the rebirth tree

Existing: rebirth resets coins and areas, keeps pets, grants a permanent coin bonus. Add a **tree** so each rebirth is a choice.

- First rebirth requires area 3 (Volcano). Cost formula exists (`rebirthBaseCost × rebirthCostGrowth^n`).
- Each rebirth grants 1 Rebirth Token (+1 extra every 5th rebirth).
- Tree nodes (Template):

| Node | Ranks | Per rank | Requires |
|---|---|---|---|
| Coins | 10 | +10% coins | none |
| Power | 10 | +8% pet damage | none |
| Luck | 5 | +3% luck | Coins 3 |
| EquipSlot | 3 | +1 equip slot | Power 5 |
| Storage | 5 | +25 storage | none |
| Offline | 4 | +1 h offline cap | Coins 5 |
| BossDamage | 5 | +10% boss damage | Power 3 |
| QuickStart | 3 | Start rebirth with area 2 / 3 / 4 unlocked | Coins 10 |
| ShowcaseSlot | 3 | +1 showcase pedestal | Storage 2 |

- One free respec per week, then 25 Gems.
- QuickStart keeps rebirth from feeling tedious.

```luau
export type RebirthNode = { id: string, displayName: string, maxRank: number, costPerRank: number,
	effect: { coins: number?, damage: number?, luck: number?, equipSlots: number?, storage: number?,
		offlineHours: number?, bossDamage: number?, quickStartArea: number?, showcaseSlots: number? },
	requires: { nodeId: string, rank: number }? }
-- add to ProgressionConfig: rebirthTree: { RebirthNode }, tokensPerRebirth: number, bonusTokenEvery: number
-- profile: rebirthTokens: number, rebirthTree: { [nodeId]: number }, lastRespec: number
```

**Acceptance criteria:** rebirth is atomic; tree effects flow through the same buff stack as everything else; the rebirth screen previews exactly what resets and what's kept.

---

## 11. Showcase plot

**Purpose:** let players show off (social proof for new players, pride for veterans).

- Every player in the server gets a row of pedestals in the hub (3 base, up to 6 with rebirth tree, +2 with a VIP-style pass later).
- Pedestals show the chosen pets at full size with their rarity effects, plus the player's name and best title.
- Other players can **Like** a showcase: 1 like per showcase per day per liker, not your own. Likes stored on the owner's profile and on a weekly OrderedDataStore leaderboard ("Most Liked Showcase").
- Likes only count from players who have played ≥10 minutes in that session (blocks alt spam).

**Acceptance criteria:** plot assignment handles 20+ players; leaving frees the plot; like spam is rate-limited server-side and persisted with `UpdateAsync`.

---

## 12. Announcements, serial numbers and the Hall of Fame

- **Server announcement:** Mythic+ hatch, any Huge, any Shiny Legendary+, Voidtouched trait.
- **Cross-server announcement** (MessagingService, topic per game): Secret+ or Huge Shiny. Batch and cap at 1 message per server per 2 s; drop excess (MessagingService limits).
- **Serial numbers:** serialized rarities get "#N" from a DataStore counter per pet using `UpdateAsync`. If the counter call fails, grant the pet without a serial and retry assignment later; never block the hatch.
- **Hall of Fame** (physical wall in the hub, refreshed every 5 minutes from OrderedDataStores/MemoryStore):
  - "First ever" plaque per Secret/Celestial/Void pet (serial #1 owner).
  - Weekly top 10: most hatches, most boss damage, most showcase likes, top clan.
  - All-time top 10 rebirths.
  - Top-1 player per weekly board gets a statue of their avatar with their best pet for the next week.

**Acceptance criteria:** leaderboard reads are cached (one read per board per 5 min per server); text shown is player names only (no free text) or filtered.

---

## 13. Clans

**Purpose:** weekly group goal; strongest long-term co-play and retention hook in the brainstorm.

- Create: 250,000 Coins × highest area order (coins sink, no Robux). Name 3-20 chars, filtered with `TextService:FilterStringAsync` (broadcast context) and stored filtered; tag 2-4 chars.
- Up to 20 members (upgrades to 30 and 40 with clan points). Roles: Owner, Officer, Member.
- Clan Points from members: hatches (1 per 10), boss damage share, Giant Chests, quests completed.
- Weekly clan leaderboard (reset Monday). Rewards next week: top 1/10/100 clans' members get +15%/+10%/+5% luck and a banner on the Hall of Fame.
- Clan perk while playing in the same server as clanmates: +5% coins per clanmate (cap +20%). This stacks with friend luck but is a separate effect.
- Data: clan record in a DataStore keyed `clan_<id>`, edited only with `UpdateAsync`; membership mirrored on the player profile; weekly points in an OrderedDataStore keyed by week.

**Acceptance criteria:** joining/leaving is consistent if two servers edit the clan at once (UpdateAsync conflict test); a kicked player loses perks on next tick; names are always filtered before display.

---

## 14. Trading (later, after inventory is proven dupe-safe)

Not in the first release. When built: server-held trade sessions, both-side confirm with a 5 s countdown that resets on any change, atomic swap in a single save step with per-pet ownership checks, trade history log, and a level/playtime gate (e.g. 2 hours played) to slow alt abuse. Season and event pets become tradeable then, which gives them lasting value.

---

## 15. Monetization (full list)

Keep everything optional, never gate areas or content behind Robux.

| Item | Type | Robux | Notes |
|---|---|---|---|
| Starter Pack | Product (once) | 79 | 10 min in; Epic pet + 3 Luck Potions + Gems |
| Extra Storage | Pass | 99 | +100 storage |
| Fast Hatch | Pass | 149 | |
| Auto Hatch | Pass | 199 | |
| Extra Equip Slots | Pass | 199 | +2 slots |
| Triple Hatch | Pass | 249 | |
| Lucky | Pass | 299 | +50% luck |
| ×2 Coins | Pass | 349 | |
| Super Lucky | Pass | 799 | +100% luck, stacks with Lucky |
| Shiny Hunter | Pass | 1,199 | ×2 shiny |
| Huge Hunter | Pass | 1,499 | ×2 huge (anchor price) |
| Luck Potion | Product | 49 | 15 min |
| Shiny Potion | Product | 99 | 15 min |
| Server Luck | Product | 199 | Whole server +100% luck 30 min, names buyer |
| Gems packs | Product | 49 / 199 / 499 / 999 | Bonus % grows with size |
| Trait Shards ×100 | Product | 49 | |
| Coins pack | Product | 49 / 199 | Scaled to the buyer's highest area |
| Season Premium | Product (per season) | 399 | Section 9 |
| Tier skips | Product | 49 / 399 | Section 9 |
| Exclusive egg | Product (rotating) | ~199 | Odds shown; hidden where paid random items are restricted |

Later: $4.99/month subscription ("Pet Club": daily Gems, monthly exclusive pet, +1 showcase slot). Subscriptions keep more revenue on renewals.

**Acceptance criteria:** every purchase grants through one idempotent `ProcessReceipt` path keyed by `PurchaseId`; pass ownership re-checked on join; every product id is config.

---

## 16. Balance targets and the balance test

Write a pure Luau module `Balance.luau` (no Roblox services) and a TestEZ spec that simulates an idle player who always equips their best pets, hatches the best affordable egg, and unlocks areas when affordable.

| Milestone | Target play time (no Robux) |
|---|---|
| First hatch | ≤ 30 s |
| Area 2 | 4-6 min |
| Area 3 | 20-35 min |
| First rebirth available | 60-90 min |
| Area 4 | 3-5 h (after 1-2 rebirths) |
| Area 5 (The Void) | 10-15 h |
| First Secret (median) | 8-12 h |
| Season tier 40 | ~5 weeks of dailies |

The test fails if any milestone is outside its range by more than 25%. Each new game copies these targets and tunes its own numbers.

---

## 17. Analytics (needed to tune the first 5 minutes)

Use `AnalyticsService`:
- `LogOnboardingFunnelStepEvent` for each onboarding step.
- `LogProgressionEvent` for area unlocks, rebirths, season tiers.
- `LogEconomyEvent` for every currency source and sink (Coins, Gems, shards) with a reason string.
- `LogCustomEvent` for hatches by rarity, boss joins, Giant Chest joins, quest completes, showcase likes.

Review weekly in Creator Analytics next to the discovery signals (play-through, D1, D2-7, D8-28, co-play).

---

## 18. Storefront: title, icon, thumbnails

- **Icon:** one big pet face, tight crop, bright warm colors, high contrast against a dark homepage. At most one word.
- **Thumbnails:** one focal subject (a Huge or Void pet), ≤5 elements, 2-3 word caps hook naming a reward ("VOID PETS!", "BOSS EVERY 30M!"). Text must read at 150 px wide.
- **Title:** `[UPDATE 3] <Game Name>` with one emoji on update weeks; plain name otherwise.
- A/B test with Roblox's built-in thumbnail testing: one change at a time, ~2 weeks each.
- Art and claims must match real gameplay (bounce penalty). Theme and look should be clearly distinct from the big pet games, since look-alikes get less reach.

---

## 19. Content cadence

- **Weekly (Saturday, before the Luck Storm):** one of: new egg, new weather, new boss, limited event pet, or new quest pool. Config + models only.
- **Monthly:** new area (eggs, breakables, boss, weather list).
- **Every 6 weeks:** new season.
- Codes: one per like milestone (1k, 5k, 10k, 25k...) and one per update, giving potions/Gems. Codes live in config with an expiry.
- Group join bonus (+10% luck) so update news reaches players.

---

## 20. Build order (suggested, fits the roadmap)

1. Step 2 core: data (with `currencies`), secure remotes, currency, areas, rebirth (no tree yet), purchases.
2. Step 3 pet engine + **breakables** (section 2) + onboarding (section 1) + balance test (section 16). This is the playable core.
3. Live timers (section 7) incl. **World Boss**, quests (8), announcements (12).
4. Traits (4), mastery (5), rebirth tree (10), Void Forge (6).
5. Season pass (9), showcase (11), Hall of Fame (12), analytics (17) pass.
6. Clans (13). Trading (14) last.

Each step ends with a security review of new remotes and a test that fresh and migrated profiles load.
