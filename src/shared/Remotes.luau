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
	"EquipPet", -- client -> server: equip/unequip by uid
	"Announce", -- server -> all: rare hatch announcements
	"UnlockArea", -- client -> server: buy the next area with coins
	"Rebirth", -- client -> server: rebirth for a permanent multiplier
}

return table.freeze(NAMES)
