--!strict
-- Server event bus. Systems fire gameplay events here; quests, season XP,
-- analytics and announcements listen without reaching into each other.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)

return table.freeze({
	CurrencyEarned = Signal.new() :: Signal.Signal<Player, Types.CurrencyId, number, string>,
	AreaUnlocked = Signal.new() :: Signal.Signal<Player, string>,
	Rebirthed = Signal.new() :: Signal.Signal<Player, number>,
	PassOwned = Signal.new() :: Signal.Signal<Player, string>,
	ProductGranted = Signal.new() :: Signal.Signal<Player, string>,
	-- Fired by step 3/4 systems:
	PetHatched = Signal.new() :: Signal.Signal<Player, Types.OwnedPet, string>, -- pet, eggId
	PetCrafted = Signal.new() :: Signal.Signal<Player, Types.OwnedPet>,
	BreakableFocused = Signal.new() :: Signal.Signal<Player, number>,
	PetEquipped = Signal.new() :: Signal.Signal<Player, string>,
	BreakableBroken = Signal.new() :: Signal.Signal<Player, string>, -- breakable id
	BossDamaged = Signal.new() :: Signal.Signal<Player, string, number>, -- boss id, damage
	BossDefeated = Signal.new() :: Signal.Signal<Player, string>,
	BossJoined = Signal.new() :: Signal.Signal<Player, string>,
	GiantChestBroken = Signal.new() :: Signal.Signal<Player, string>, -- area id
	QuestClaimed = Signal.new() :: Signal.Signal<Player, string>,
	WeatherChanged = Signal.new() :: Signal.Signal<string, string?>, -- area id, weather id
})
