--!strict
-- Walled City Express (城寨快遞) — Server RemoteEvent Input & Math Sanitizer
-- Blocks NaN (0/0), ±math.huge, degenerate zero-length Vector3.Unit, oversized strings,
-- and control-character exploit payloads across all OnServerEvent boundaries.

local RemoteSanitizer = {}

function RemoteSanitizer.isFiniteNumber(val: unknown, maxAbs: number?): boolean
	if typeof(val) ~= "number" then
		return false
	end
	local n = val :: number
	local limit = maxAbs or 1e12
	-- n == n rejects IEEE-754 NaN; math.abs(n) <= limit rejects ±math.huge
	return n == n and math.abs(n) <= limit
end

function RemoteSanitizer.toFiniteNumber(val: unknown, minVal: number, maxVal: number): number?
	if not RemoteSanitizer.isFiniteNumber(val, 1e12) then
		return nil
	end
	local n = val :: number
	return math.clamp(n, minVal, maxVal)
end

function RemoteSanitizer.toFiniteIntInRange(val: unknown, minVal: number, maxVal: number): number?
	if not RemoteSanitizer.isFiniteNumber(val, 1e12) then
		return nil
	end
	local n = math.floor(val :: number)
	if n < minVal or n > maxVal then
		return nil
	end
	return n
end

function RemoteSanitizer.isFiniteVector3(val: unknown, maxComponentAbs: number?): boolean
	if typeof(val) ~= "Vector3" then
		return false
	end
	local v = val :: Vector3
	local cap = maxComponentAbs or 1e5
	return v.X == v.X
		and v.Y == v.Y
		and v.Z == v.Z
		and math.abs(v.X) <= cap
		and math.abs(v.Y) <= cap
		and math.abs(v.Z) <= cap
end

function RemoteSanitizer.toSafeUnitVector3(val: unknown, fallback: Vector3): Vector3
	if not RemoteSanitizer.isFiniteVector3(val, 1e5) then
		return fallback
	end
	local v = val :: Vector3
	local mag = v.Magnitude
	if mag ~= mag or mag <= 0.05 or mag > 1e6 then
		return fallback
	end
	return v / mag
end

function RemoteSanitizer.toSafeHorizontalUnit(v: Vector3, fallback: Vector3?): Vector3
	local fb = fallback or Vector3.zAxis
	local flat = Vector3.new(v.X, 0, v.Z)
	local mag = flat.Magnitude
	if mag ~= mag or mag <= 0.01 or mag > 1e6 then
		return fb
	end
	return flat / mag
end

function RemoteSanitizer.toBoundedString(val: unknown, maxLen: number?): string?
	if typeof(val) ~= "string" then
		return nil
	end
	local s = val :: string
	local cap = maxLen or 64
	if #s == 0 or #s > cap then
		return nil
	end
	if string.find(s, "%c") ~= nil then
		return nil
	end
	return s
end

return RemoteSanitizer
