--!strict
-- The contract between the map and the gameplay systems. The map (generated
-- by Server/Systems/World, or hand-built in Studio under Workspace.Map) tags
-- instances with these CollectionService tags; systems find them by tag and
-- never by path.
--
-- StreamingEnabled is on, so on the client a tagged instance may arrive late
-- or leave again. Client code must use GetInstanceAddedSignal and
-- GetInstanceRemovedSignal, not a one-time GetTagged().
--
-- Attributes on tagged instances are display hints only. The server always
-- checks costs and unlocks against ActiveGame config, never the attribute.

return table.freeze({
	-- Model, attribute EggId. Children: Base (prompt anchor), Egg, HatchCamera.
	EggStand = "EggStand",
	-- Part, attributes AreaId and Cost. Not collidable from the map side;
	-- Economy decides per player who may pass.
	AreaGate = "AreaGate",
	-- Part covering the area's floor, attribute AreaId.
	AreaZone = "AreaZone",
	-- Invisible Part, attribute AreaId. Breakables spawn inside its bounds.
	BreakableRegion = "BreakableRegion",
	-- Invisible Part, attribute AreaId. Teleport target for the area.
	AreaSpawn = "AreaSpawn",
	-- Model, attribute AreaId. Children: Floor, Center (PrimaryPart).
	BossArena = "BossArena",
	-- Model. Child Counter is the prompt anchor.
	ServerShop = "ServerShop",
	-- Part, attribute Board = "Hatches" | "Rebirths" | "Rarest".
	Leaderboard = "Leaderboard",
})
