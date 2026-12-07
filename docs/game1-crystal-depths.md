# Game #1: Pet Universe: Crystal Depths

Design spec batch 2 (2026-12-07). This is the content for the first game built
on the framework, plus the events calendar and UI rules that every game shares.
The systems are in [design-spec.md](design-spec.md). Everything here is config
for `src/shared/Games/CrystalDepths/` (a copy of `Template`), except section 6
(UI) and section 7 (events), which are framework features.

All names are original, generic words. Check them against `COMPLIANCE.md` §2 before you ship.

## 1. Pitch

**Your pets dig down.** Each layer of the cave is deeper, stranger and more
valuable, until you reach the Void Core at the bottom. Pets break crystals
for coins, you hatch geode eggs to find better pets, and the World Boss
climbs up out of the dark every 30 minutes.

- **What makes it different from the big pet games:** a vertical descent
  instead of side-by-side worlds, and a glowing-crystal-in-the-dark look
  instead of bright grass worlds. Every layer has one signature crystal color,
  so screenshots read instantly.
- **Title: Pet Universe: Crystal Depths** (chosen by Nick). "Pet" leads for
  search and the subtitle carries the theme. Config: `displayName = "Pet Universe: Crystal Depths"`,
  folder/id stays `CrystalDepths`.
- **Franchise:** later simulators on this framework can use the same pattern,
  "Pet Universe: <Theme>", so players recognize the series. Cross-promote between
  games with the group and a portal or banner that leads to the next game.
- **Icon:** one Huge pet's face lit from below by a glowing crystal, warm
  orange/gold rim light on a deep purple background.
- **Thumbnails (A/B test these two first):**
  1. A Huge Void pet bursting out of cracked crystal. Hook: "DIG TO THE VOID!"
  2. A player with a crowd of glowing pets in front of a giant chest. Hook: "BOSS EVERY 30M!"

## 2. Layers (areas)

Five at launch, then one new layer a month. Unlock costs and balance numbers
come from `design-spec.md` §2. The balance test there has the final say.

| # | id | Name | Signature color | Mood | Top rarity in its eggs |
|---|---|---|---|---|---|
| 1 | GlimmerBurrows | Glimmer Burrows | Soft teal | Cozy dirt tunnels with roots and lanterns | Mythic (very rare) |
| 2 | GeodeGrotto | Geode Grotto | Amethyst purple | Giant hollow geodes | Mythic |
| 3 | FungalHollow | Fungal Hollow | Bioluminescent green | Glowing mushroom forest | Secret (very rare) |
| 4 | MagmaVeins | Magma Veins | Molten orange | Lava rivers, obsidian bridges | Secret |
| 5 | VoidCore | The Void Core | Inverted purple/black | Floating rock, broken gravity, fallen stars | Celestial, Void |

**Flavor that ties the rarities together:** Celestial pets are made from
*fallen stars* buried deep in the cave. Void pets come from the hole at the
very bottom. That's why both only appear in the deepest layers.

**Later layers (monthly):** Sunken Ruins (blue, flooded temple), Frostvein
Caverns (ice, ties into the winter event), Crystal Heart (prismatic, the
heart of the mountain), Abyssal Trench.

**Layer transitions:** an elevator/drill shaft between layers. Unlocking a
layer plays a 3-second drill-down cutscene, which is the "big door moment"
from onboarding.

## 3. Pet roster (launch: 36 pets)

Model brief = what to give the 3D artist or Meshy prompt. Every pet: chunky,
round, readable at small size, one glowing crystal feature in the layer color.
Power numbers are first-pass. Scale them with the balance test.

### Layer 1: Glimmer Egg (100 coins)
| id | Name | Rarity | basePower | Weight | Huge? | Model brief |
|---|---|---|---|---|---|---|
| Pebblepup | Pebblepup | Common | 1 | 60 | no | Small dog made of rounded gray pebbles |
| Rootmole | Root Mole | Uncommon | 2 | 25 | no | Mole with a root tangled around it like a scarf |
| Lanternbug | Lantern Bug | Rare | 5 | 10 | no | Beetle with a glowing teal lantern abdomen |
| Quartzfox | Quartz Fox | Epic | 12 | 4 | no | Fox with clear quartz spikes along its tail |
| Glimmerowl | Glimmer Owl | Legendary | 40 | 0.9 | no | Owl with teal crystal feathers |
| Burrowking | Burrow King | Mythic | 150 | 0.1 | yes | Crowned badger with a teal crystal crown |

### Layer 2: Geode Egg (4,000 coins)
| id | Name | Rarity | basePower | Weight | Huge? | Model brief |
|---|---|---|---|---|---|---|
| Geodecat | Geode Cat | Common | 40 | 60 | no | Cat whose back is a cracked-open geode |
| Amethystsnail | Amethyst Snail | Uncommon | 80 | 25 | no | Snail with an amethyst cluster shell |
| Shardhare | Shard Hare | Rare | 200 | 10 | no | Rabbit with crystal ears |
| Prismbat | Prism Bat | Epic | 480 | 4 | no | Bat with translucent purple wings |
| Gemgolem | Gem Golem | Legendary | 1,600 | 0.9 | no | Tiny golem with gem fists |
| Amethystdrake | Amethyst Drake | Mythic | 6,000 | 0.1 | yes | Small dragon covered in amethyst plates |

### Layer 3: Spore Egg (200,000 coins)
| id | Name | Rarity | basePower | Weight | Huge? | Model brief |
|---|---|---|---|---|---|---|
| Capling | Capling | Common | 1,600 | 60 | no | Walking mushroom with stubby legs |
| Glowtoad | Glow Toad | Uncommon | 3,200 | 25 | no | Toad with glowing green spots |
| Mossling | Mossling | Rare | 8,000 | 10 | no | Mossy sloth with mushrooms growing on it |
| Sporemoth | Spore Moth | Epic | 19,000 | 4 | no | Moth trailing glowing spores |
| Myceliumelk | Mycelium Elk | Legendary | 64,000 | 0.89 | no | Elk with glowing mushroom antlers |
| Fungalwyrm | Fungal Wyrm | Mythic | 240,000 | 0.1 | yes | Serpent made of shelf fungus |
| Hollowsprite | Hollow Sprite | Secret | 1,600,000 | 0.01 | yes | Floating spirit, mushroom cap hat, glitch effect |

### Layer 4: Magma Egg (15,000,000 coins)
| id | Name | Rarity | basePower | Weight | Huge? | Model brief |
|---|---|---|---|---|---|---|
| Cindercrab | Cinder Crab | Common | 64,000 | 60 | no | Crab with an obsidian shell and lava cracks |
| Embersalamander | Ember Salamander | Uncommon | 130,000 | 25 | no | Salamander with flame-tipped tail |
| Obsidianram | Obsidian Ram | Rare | 320,000 | 10 | no | Ram with glassy black horns |
| Magmahound | Magma Hound | Epic | 770,000 | 4 | no | Dog made of cooling lava |
| Forgephoenix | Forge Phoenix | Legendary | 2,600,000 | 0.89 | no | Phoenix with molten metal feathers |
| Veintitan | Vein Titan | Mythic | 9,600,000 | 0.1 | yes | Hulking golem with lava rivers for veins |
| Coreserpent | Core Serpent | Secret | 64,000,000 | 0.01 | yes | Lava serpent coiled around a glowing core |

### Layer 5: Void Egg (1,800,000,000 coins)
| id | Name | Rarity | basePower | Weight | Huge? | Model brief |
|---|---|---|---|---|---|---|
| Nullwisp | Null Wisp | Mythic | 380,000,000 | 70 | yes | Black flame wisp with white eyes |
| Riftlynx | Rift Lynx | Mythic | 500,000,000 | 25 | yes | Lynx with a tear in space for a body pattern |
| Gravitywhale | Gravity Whale | Secret | 2,500,000,000 | 4.9999 | yes | Tiny floating whale orbiting rocks |
| Starfallstag | Starfall Stag | Celestial | 15,000,000,000 | 0.0001 | yes | Stag with fallen-star antlers, star cloak |
| Cometkit | Comet Kit | Celestial | 18,000,000,000 | 0.00005 | yes | Fox kit with a comet tail |
| Voidmaw | The Void Maw | Void | 100,000,000,000 | 0.000004 | yes | Round inverted-color creature, a hole for a mouth |

### Special pets
| id | Name | Rarity | Source |
|---|---|---|---|
| Partymole | Party Mole | Legendary | Party Egg (3+ players), layer 1-2 |
| Riftmoth | Rift Moth | Secret | Rift Egg during Void Rift weather |
| Boss pets | see §4 | Mythic (Huge rare) | World Boss drops |
| Seasonpet_S1 | Drill Pup | Epic (premium tier 1), Huge at tier 40 | Season 1: "Deep Dig" |

## 4. World Bosses (one per tier, rotates per 30-min slot)

| id | Name | Tier area | Boss pet drop | Look |
|---|---|---|---|---|
| PebbleTitan | Pebble Titan | GlimmerBurrows | Pebble Titan Jr. | Huge pile of rolling boulders with eyes |
| GeodeTyrant | Geode Tyrant | GeodeGrotto | Tyrant Shard | Crystal T-rex shape, purple |
| SporeMother | Spore Mother | FungalHollow | Spore Child | Giant mushroom queen spraying spores |
| MagmaWyrm | Magma Wyrm | MagmaVeins | Wyrmling | Lava serpent rising from a pool |
| HollowEye | The Hollow Eye | VoidCore | Little Eye | Giant floating eye surrounded by debris |

The boss for a slot is the tier matching the highest layer any participant has
unlocked, so new players fight Pebble Titan while veterans get the Hollow Eye.
Telegraphs reuse the same three attacks (slam circle, add wave, sweep line)
reskinned per boss. Only new art is needed per boss.

## 5. Weather and breakables (reskins of the Template)

| Template id | Crystal Depths name | Effect |
|---|---|---|
| MeteorShower | **Crystal Bloom** | ×3 Golden chance (crystals sparkle gold) |
| Eclipse | **Starfall** | ×2 Shiny chance (falling star particles) |
| RainbowSkies | **Prism Glow** | +50% luck |
| VoidRift | **Void Rift** | Opens the Rift Egg (layers 4-5) |
| new | **Geode Burst** | ×2 breakable spawn rate and ×1.5 Crystal share for 5 min |

Geode Burst needs one new buff field: `breakableSpawn: number?` in `BuffEffect`.

Breakable skins per layer: CoinPile = ore pile, Crystal = layer-color crystal
cluster, Chest = miner's chest, GiantChest = **Mother Lode** (huge glowing vein).
The Mother Lode announcement: "A Mother Lode is surfacing in Geode Grotto!"

## 6. UI rules (framework-wide)

Most Roblox players are on phones, so design for a phone first and check on a
small screen every time.
([Roblox UI/UX guide](https://create.roblox.com/docs/production/game-design/ui-ux-design))

**Layout**
- Top center: currencies (Coins, Gems, then shards only once you have some).
- Left edge, vertical stack: Pets, Eggs/Index, Quests, Shop, Rebirth. Red dot badges for "something new".
- Right edge: live timers stacked (World Boss countdown, current weather with time left, shop restock). Tap a timer to see details.
- Bottom center: nothing permanent. Reserved for the hatch reveal and the jump button on mobile.
- Never cover the middle of the screen except during a hatch reveal or a window the player opened.
- Touch targets at least 44×44 pt. Use `UIScale`/scale-based sizing, test at 16:9, 19.5:9 and tablet 4:3.

**Hatching**
- Reveal animation ≤ 2.5 s (1.2 s with Fast Hatch). Settings: "Skip animation for Rare and below".
- Triple hatch reveals all three side by side, best one last.
- Odds billboard floats above every egg (generated from the server's roll function), with the player's current luck multiplier and pity meter.
- Rarity is always shown by color **and** label/icon (colorblind-safe).

**Inventory**
- Grid with sort (power, rarity, newest) and filters (rarity, variant, trait, layer).
- "Equip Best", "Lock", and "Mass recycle unlocked below rarity X" (one confirm, with a count). Locked, equipped, Huge and serialized pets are never in a mass action.
- Tap a pet for details: power breakdown (base × variant × shiny × huge × level × trait), trait, serial number, hatch date.
- "New" badge until viewed.

**Notifications**
- One toast queue in the top right, max 3 visible, newest on top. Cross-server announcements are smaller and grayer than your own server's.
- Your own Secret+ hatch: full-screen flash + sound + chat message for the server.

**Shop**
- First tab "Featured": starter pack (until bought), current season, best-value Gems pack.
- Real Roblox purchase prompts only. No fake countdowns or "only 2 left" on things that aren't actually limited.
- Paid random items show odds before purchase, and are hidden for players where `ArePaidRandomItemsRestricted` is true.

**Settings**
- Low graphics (fewer particles), hide other players' pets, hide other players' hatch effects, music/SFX volume, skip hatch animation.
- Render cap: show at most 6 pets per other player (yours always shows all).

**Acceptance criteria:** every screen usable on a 6" phone in portrait-locked
landscape; every window closes with one tap; no UI element over the joystick
or jump button.

## 7. Events calendar (framework feature + Crystal Depths content)

### Launch timing
Platform traffic is lowest in January and September, highest in June-July
and the December holidays. Mid-December is crowded by established games.
([seasonal timing](https://rolearn.dev/guidance/roblox-game-launch-timing-seasonal-strategy))

- **Soft launch: mid-January 2027.** Low competition. Fix bugs and tune the first 5 minutes against real numbers.
- **Push: late May / June 2027.** Big update + thumbnail refresh + paid ads (if any) to catch summer traffic.
- Release updates **early morning US time** (e.g. 9 AM Eastern) so players have the whole day.

### Use Roblox Experience Events for every event
Roblox's built-in Experience Events give an RSVP "Notify Me" button,
inbox/push notifications when the event starts, and an event page. Events with
1,000+ RSVPs can appear in Trending Events. Limits: 10 ongoing or upcoming
events at a time, and update announcements are 60 characters and at most
once every 3 days. Use a unique event thumbnail each time.
([Experience events docs](https://create.roblox.com/docs/production/promotion/experience-events))

- Create the next event's page **one week ahead** and put "RSVP for 2× luck at launch" in the description.
- Give everyone who joins in the first hour of an event a free 15-min Luck Potion (rewards RSVP-ers without checking RSVP status).

### Event framework (config shape)
```luau
export type EventDef = {
	id: string,
	displayName: string,
	startsAt: number, endsAt: number, -- UTC, usually 14 days
	currency: string, -- event currency id, e.g. "Heartstones"; earned from breakables, boss, quests
	breakableSkin: string?, -- reskins Chest/GiantChest during the event
	eggs: { string }, -- EggDef ids with availableUntil = endsAt
	quests: { string }, -- event QuestDef ids
	milestones: { { points: number, reward: SeasonReward } }, -- free event track
	buff: string?, -- event-wide buff, e.g. +25% luck in the event zone
	zoneModel: string?, -- event hub area (one per event, reused yearly)
}
-- add to GameConfig: events: { EventDef }
-- profile: eventCurrency: { [eventId]: number }, eventMilestones: { [eventId]: { number } }
```
Rules: event currency is converted to Gems at a fixed rate when the event ends
(never lost). Event pets become unobtainable after `endsAt` (trade value
later). Events reuse their zone model every year with new pets.

### Crystal Depths 2027 calendar (two-week events, ~monthly)
| Dates (approx.) | Event | Event currency | Hook |
|---|---|---|---|
| Jan 16-30 | Frostvein Opening (launch event) | Frost Shards | Launch luck storm every evening, ice pets |
| Feb 6-20 | Heartstone Hunt | Heartstones | Pink crystal pets, co-op Party Egg luck doubled |
| Mar 13-27 | Lucky Lode (spring break / St. Patrick's) | Clover Ore | Gold-green pets, ×2 Golden all event |
| Apr 3-17 | Egg Dig (Easter) | Painted Geodes | Hidden geode eggs around every layer |
| May 22-Jun 5 | **Summer Surge (big push update)** | Sun Gems | New layer + Season 2 + thumbnail refresh |
| Jul 3-17 | Lava Festival | Ember Coins | Magma Veins party zone, fireworks boss |
| Aug 7-21 | Treasure Hunt | Map Fragments | Chest-hunt across layers before school starts |
| Sep | (quiet, polish month) | none | Bug fixes, QoL, a small weekly drop only |
| Oct 16-30 | Haunted Mines | Soul Lanterns | Ghost pets, night-time boss variant |
| Nov 13-27 | Harvest Hollow | Golden Acorns | Fungal Hollow festival, gratitude daily gifts |
| Dec 11-Jan 1 | Glacier Gala (winter) | Snow Crystals | Advent calendar: one free gift per day |

Weekly drops (`design-spec.md` §19) continue between events. Seasons (6 weeks)
run independently, starting Season 1 "Deep Dig" at launch.

## 8. Build checklist for this batch

1. Copy `Games/Template` to `Games/CrystalDepths`, point `ActiveGame` at it.
2. Fill layers (§2), pets/eggs (§3), bosses (§4), weather/breakable skins (§5) as config. Placeholder models (colored Parts) until art exists.
3. Add `breakableSpawn` to `BuffEffect` (§5).
4. Build the UI kit to §6 (can start with the HUD and hatch reveal).
5. Add the `EventDef` system (§7) after quests and the season pass, since it reuses both.
6. Run the balance test against the Crystal Depths numbers and adjust powers/costs.
