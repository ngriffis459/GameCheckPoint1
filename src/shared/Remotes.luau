--!strict
-- The single list of remotes. The server creates them at startup; the client
-- only waits for them. Adding a remote is one line here.

export type RemoteName =
	"StateSnapshot"
	| "Notify"
	| "HatchEgg"
	| "EquipPet"
	| "Announce"
	| "UnlockArea"
	| "Rebirth"

local NAMES: { RemoteName } = {
	"StateSnapshot", -- server -> client: profile replication
	"Notify", -- server -> client: toast messages (offline earnings, streak, purchases)
	"HatchEgg", -- client -> server: request a hatch (server rolls)
	"HatchResult", -- server -> client: hatched pets, for the reveal
	"EquipPet", -- client -> server: equip/unequip by uid
	"EquipBest", -- client -> server: equip strongest pets
	"LockPet", -- client -> server: lock/unlock a pet (locked pets are never consumed)
	"CraftPet", -- client -> server: craft 5 matching pets into the next variant
	"Announce", -- server -> all: rare hatch announcements
	"UnlockArea", -- client -> server: buy the next area with coins
	"Rebirth", -- client -> server: rebirth for a permanent multiplier
	"FocusBreakable", -- client -> server: send pets at a breakable id
	"BreakableEvents", -- server -> client: batched spawn/hp/despawn updates
	"LiveState", -- server -> client: weather, shop, boss, Giant Chest and event timers
	"BuyShopItem", -- client -> server: buy a server shop slot
	"ClaimQuest", -- client -> server: claim a finished quest ("Daily" | "Weekly", index)
	"RerollQuest", -- client -> server: reroll a daily quest (free once per day)
	"ClaimSeasonReward", -- client -> server: claim a season tier ("Free" | "Premium", tier)
}

return table.freeze(NAMES)
