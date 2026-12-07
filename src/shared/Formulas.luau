--!strict
-- Pure progression math shared by server (authoritative) and client (UI).

local Formulas = {}

function Formulas.rebirthCost(baseCost: number, growth: number, rebirths: number): number
	return math.floor(baseCost * growth ^ rebirths)
end

function Formulas.rebirthCoinMultiplier(bonusPerRebirth: number, rebirths: number): number
	return 1 + bonusPerRebirth * rebirths
end

-- Offline earnings: a fraction of the player's last known rate, capped.
function Formulas.offlineCoins(ratePerSecond: number, secondsAway: number, capHours: number): number
	local seconds = math.clamp(secondsAway, 0, capHours * 3600)
	return math.floor(ratePerSecond * seconds * 0.25)
end

-- Login streak: returns the new streak given the last login and now (unix).
function Formulas.nextStreak(
	lastLogin: number,
	now: number,
	streak: number,
	maxDays: number
): (number, boolean)
	local lastDay = math.floor(lastLogin / 86400)
	local today = math.floor(now / 86400)
	if today == lastDay then
		return streak, false -- already counted today
	elseif today == lastDay + 1 then
		return (streak % maxDays) + 1, true
	end
	return 1, true
end

return Formulas
