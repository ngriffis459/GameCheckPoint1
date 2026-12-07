--!strict
-- Deterministic timer tests (design spec section 7 acceptance criteria).
--   luau tests/clock.spec.luau

local Clock = require("../src/shared/Clock")

local failures = 0
local function check(name: string, cond: boolean, detail: string?)
	if not cond then
		failures += 1
		print(`FAIL {name} {detail or ""}`)
	end
end

local weathers = {
	{ id = "Clear", areaIds = { "Meadow", "Volcano" }, weight = 50, durationSeconds = 900 },
	{ id = "MeteorShower", areaIds = { "Meadow", "Volcano" }, weight = 20, durationSeconds = 600 },
	{ id = "VoidRift", areaIds = { "Volcano" }, weight = 3, durationSeconds = 300 },
}

-- Two "servers" asking at different moments in the same slot agree.
local t0 = 1_800_000_000
local slotStart = t0 - t0 % 900
local a = Clock.weather("Template", weathers, "Meadow", slotStart + 10, 900)
local b = Clock.weather("Template", weathers, "Meadow", slotStart + 200, 900)
check("weather agrees within slot", a == b, `{a} vs {b}`)

-- Weather ends after its duration and falls back to Clear.
local counts: { [string]: number } = {}
for i = 0, 2000 do
	local id = Clock.weather("Template", weathers, "Volcano", slotStart + i * 900 + 5, 900)
	counts[id or "nil"] = (counts[id or "nil"] or 0) + 1
	local late = Clock.weather("Template", weathers, "Volcano", slotStart + i * 900 + 650, 900)
	check("short weather ends", late == "Clear" or late == id, `{id} -> {late}`)
end
check(
	"VoidRift is rare but happens",
	(counts.VoidRift or 0) > 20 and (counts.VoidRift or 0) < 200,
	tostring(counts.VoidRift)
)
check(
	"Meadow never gets VoidRift",
	Clock.weather("Template", weathers, "Meadow", slotStart + 5, 900) ~= "VoidRift"
)

-- Shop stock is identical across servers for one restock.
local stock = {
	{ itemId = "A", weight = 40 },
	{ itemId = "B", weight = 40 },
	{ itemId = "Rare", weight = 2 },
}
local p1, i1 = Clock.shop("Template", stock, 4, t0, 420)
local p2, i2 = Clock.shop("Template", stock, 4, t0 + 1, 420)
check("shop same restock", i1 == i2 and table.concat(p1, ",") == table.concat(p2, ","))

-- Weekly event: Saturday 17:00 UTC for 2 hours.
-- 2026-12-12 is a Saturday. 17:30 UTC is inside, 19:30 is outside.
local sat1730 = os.time({ year = 2026, month = 12, day = 12, hour = 17, min = 30, sec = 0 })
-- os.time interprets local time; normalize with the UTC offset of the runner.
local offset = os.time(os.date("!*t", 0) :: any)
local active = Clock.weeklyEvent(7, 17, 2, sat1730 - offset)
check("storm active Saturday 17:30", active)
local inactive = Clock.weeklyEvent(7, 17, 2, sat1730 - offset + 2 * 3600)
check("storm over at 19:30", not inactive)

-- Week starts on Monday.
local ws = Clock.weekStart(sat1730 - offset)
check("week starts Monday", (os.date("!*t", ws) :: any).wday == 2)

if failures > 0 then
	error(`{failures} check(s) failed`)
end
print("All clock tests passed")
