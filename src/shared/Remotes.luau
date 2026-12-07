--!strict
-- The single list of remotes. The server creates them at startup; the client
-- only waits for them. Adding a remote is one line here.

export type RemoteName = "StateSnapshot" | "HatchEgg" | "EquipPet" | "Announce"

local NAMES: { RemoteName } = {
	"StateSnapshot", -- server -> client: profile replication
	"HatchEgg", -- client -> server: request a hatch (server rolls)
	"EquipPet", -- client -> server: equip/unequip by uid
	"Announce", -- server -> all: rare hatch announcements
}

return table.freeze(NAMES)
