--!strict
-- Validators for untrusted remote arguments. Every check rejects NaN and
-- infinities. Use these at the top of every server handler.

local Guard = {}

function Guard.isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
end

function Guard.isInteger(value: unknown, min: number, max: number): boolean
	if not Guard.isFiniteNumber(value) then
		return false
	end
	local n = value :: number
	return n == math.floor(n) and n >= min and n <= max
end

function Guard.isString(value: unknown, maxLength: number): boolean
	return typeof(value) == "string" and #(value :: string) > 0 and #(value :: string) <= maxLength
end

function Guard.isBoolean(value: unknown): boolean
	return typeof(value) == "boolean"
end

return Guard
