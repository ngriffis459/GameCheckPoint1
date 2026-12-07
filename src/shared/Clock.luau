--!strict
-- Deterministic live timers (design spec sections 0 and 7). Every server
-- computes weather, shop stock, boss slots and events from UTC time and a
-- seed, so all servers agree without cross-server messaging.
-- Pure: no Roblox services, no requires.

local Clock = {}

-- 31-bit string/number hash (djb2 variant). Stable across servers.
function Clock.hash(...: string | number): number
	local h = 5381
	for _, part in { ... } do
		local str = tostring(part)
		for i = 1, #str do
			h = (h * 33 + string.byte(str, i)) % 2147483647
		end
		h = (h * 33 + 124) % 2147483647 -- separator
	end
	return h
end

-- Seeded RNG (xorshift32) returning floats in [0, 1).
function Clock.rng(seed: number): () -> number
	local state = bit32.bor(seed % 4294967296, 1)
	return function()
		state = bit32.bxor(state, bit32.lshift(state, 13))
		state = bit32.bxor(state, bit32.rshift(state, 17))
		state = bit32.bxor(state, bit32.lshift(state, 5))
		return state / 4294967296
	end
end

function Clock.slot(now: number, slotSeconds: number): (number, number, number)
	local index = math.floor(now / slotSeconds)
	local startsAt = index * slotSeconds
	return index, startsAt, startsAt + slotSeconds
end

local function weightedPick<T>(items: { T }, weightOf: (T) -> number, rng: () -> number): T?
	local total = 0
	for _, item in items do
		total += weightOf(item)
	end
	local pick = rng() * total
	for _, item in items do
		pick -= weightOf(item)
		if pick < 0 then
			return item
		end
	end
	return items[#items]
end

type WeatherLite = { id: string, areaIds: { string }, weight: number, durationSeconds: number }

-- Weather for an area right now. Each slot rolls one weather, which lasts
-- its duration from the slot start; the rest of the slot is the fallback
-- (the first weather listed, usually Clear). Returns weather id and end time.
function Clock.weather(
	gameId: string,
	weathers: { WeatherLite },
	areaId: string,
	now: number,
	slotSeconds: number
): (string?, number)
	local candidates = {}
	for _, w in weathers do
		if table.find(w.areaIds, areaId) then
			table.insert(candidates, w)
		end
	end
	local index, startsAt, endsAt = Clock.slot(now, slotSeconds)
	local rng = Clock.rng(Clock.hash(gameId, "weather", areaId, index))
	local picked = weightedPick(candidates, function(w)
		return w.weight
	end, rng)
	if not picked then
		return nil, endsAt
	end
	local activeUntil = startsAt + picked.durationSeconds
	if now < activeUntil then
		return picked.id, math.min(activeUntil, endsAt)
	end
	local fallback = candidates[1]
	return if fallback then fallback.id else nil, endsAt
end

type StockLite = { itemId: string, weight: number }

-- Server shop stock for the current restock. Returns slot picks (indexes
-- into the stock list), the restock index and when the next restock lands.
function Clock.shop(
	gameId: string,
	stock: { StockLite },
	slots: number,
	now: number,
	restockSeconds: number
): ({ number }, number, number)
	local index, _, endsAt = Clock.slot(now, restockSeconds)
	local rng = Clock.rng(Clock.hash(gameId, "shop", index))
	local indexes = {}
	for i = 1, #stock do
		indexes[i] = i
	end
	local picks = {}
	for _ = 1, slots do
		local i = weightedPick(indexes, function(idx)
			return stock[idx].weight
		end, rng)
		table.insert(picks, i :: number)
	end
	return picks, index, endsAt
end

-- Index of an item in a list, picked deterministically for a slot.
function Clock.rotate(gameId: string, systemId: string, count: number, slotIndex: number): number
	if count <= 0 then
		return 0
	end
	return Clock.hash(gameId, systemId, slotIndex) % count + 1
end

-- Weekly event window. weekday: 1 = Sunday ... 7 = Saturday (UTC).
function Clock.weeklyEvent(
	weekday: number,
	hourUtc: number,
	durationHours: number,
	now: number
): (boolean, number)
	local t = os.date("!*t", now) :: any
	local secondsIntoWeek = ((t.wday - 1) * 24 + t.hour) * 3600 + t.min * 60 + t.sec
	local startInWeek = ((weekday - 1) * 24 + hourUtc) * 3600
	local week = 7 * 24 * 3600
	local sinceStart = (secondsIntoWeek - startInWeek) % week
	local duration = durationHours * 3600
	if sinceStart < duration then
		return true, now + (duration - sinceStart)
	end
	return false, now + (week - sinceStart) -- next start
end

-- Start of the current UTC day, and of the current week (Monday 00:00 UTC).
function Clock.dayStart(now: number): number
	return now - now % 86400
end

function Clock.weekStart(now: number): number
	local t = os.date("!*t", now) :: any
	local daysSinceMonday = (t.wday + 5) % 7
	return Clock.dayStart(now) - daysSinceMonday * 86400
end

return Clock
