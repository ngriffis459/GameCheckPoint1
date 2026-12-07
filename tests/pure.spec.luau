--!strict
-- Pure-logic tests that run outside Roblox with the Luau CLI:
--   luau tests/pure.spec.luau
-- Covers progression math and remote argument guards.

local Formulas = require("../src/shared/Formulas")
local Guard = require("../src/shared/Util/Guard")

local failures = 0
local function check(name: string, cond: boolean)
	if not cond then
		failures += 1
		print(`FAIL {name}`)
	end
end

-- Guard rejects hostile numbers
check("NaN rejected", not Guard.isFiniteNumber(0 / 0))
check("inf rejected", not Guard.isFiniteNumber(math.huge))
check("-inf rejected", not Guard.isFiniteNumber(-math.huge))
check("string rejected", not Guard.isFiniteNumber("5"))
check("integer ok", Guard.isInteger(3, 1, 10))
check("fraction rejected", not Guard.isInteger(3.5, 1, 10))
check("out of range rejected", not Guard.isInteger(11, 1, 10))
check("empty string rejected", not Guard.isString("", 10))
check("long string rejected", not Guard.isString(string.rep("a", 11), 10))
check("string ok", Guard.isString("MeadowEgg", 64))

-- Rebirth cost grows geometrically
check("rebirth 0", Formulas.rebirthCost(1000, 3, 0) == 1000)
check("rebirth 2", Formulas.rebirthCost(1000, 3, 2) == 9000)
check("rebirth mult", Formulas.rebirthCoinMultiplier(0.25, 4) == 2)

-- Offline earnings are capped and never negative
check("offline cap", Formulas.offlineCoins(100, 10 * 3600, 4) == math.floor(100 * 4 * 3600 * 0.25))
check("offline negative", Formulas.offlineCoins(100, -50, 4) == 0)

-- Login streak
local day = 86400
local s1, a1 = Formulas.nextStreak(0, day * 10 + 5, 3, 7)
check("streak broken resets", s1 == 1 and a1)
local s2, a2 = Formulas.nextStreak(day * 10, day * 11 + 5, 3, 7)
check("streak advances", s2 == 4 and a2)
local s3, a3 = Formulas.nextStreak(day * 10, day * 10 + 500, 3, 7)
check("same day no change", s3 == 3 and not a3)
local s4 = Formulas.nextStreak(day * 10, day * 11, 7, 7)
check("streak wraps after max", s4 == 1)

if failures > 0 then
	error(`{failures} test(s) failed`)
end
print("All pure tests passed")
