--!strict
-- Selects which game's content this place runs. To make a new simulator,
-- copy Games/Template to Games/<YourGame>, edit its config, and point this
-- require at it. Systems only ever read content through this module.

local Types = require(script.Parent.Types)

local config: Types.GameConfig = require(script.Parent.Games.CrystalDepths)

return config
