--!strict
-- Per-player, per-key token buckets. First line of every remote handler.

local Players = game:GetService("Players")

type Bucket = { tokens: number, last: number }

local buckets: { [Player]: { [string]: Bucket } } = {}
local strikes: { [Player]: number } = {}

local RateLimit = {}

function RateLimit.allow(player: Player, key: string, ratePerSec: number, burst: number): boolean
	local now = os.clock()
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local b = playerBuckets[key]
	if not b then
		b = { tokens = burst, last = now }
		playerBuckets[key] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.last) * ratePerSec)
	b.last = now
	if b.tokens < 1 then
		local count = (strikes[player] or 0) + 1
		strikes[player] = count
		if count % 200 == 0 then
			warn(`[RateLimit] {player.UserId} hit limits {count} times`)
		end
		return false
	end
	b.tokens -= 1
	return true
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
	strikes[player] = nil
end)

return RateLimit
