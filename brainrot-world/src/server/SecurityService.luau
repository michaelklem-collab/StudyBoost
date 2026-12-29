--!nonstrict
-- The only door from the clients into the game. Every request comes through one RemoteFunction,
-- is checked against the shape its handler declared, and is rate limited per player.
-- A handler returns ok, result-or-reason.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local S = {}
local handlers = {} -- [action] = {spec, run, rate, burst}
local buckets = {} -- [player] = {[action] = {tokens, at}}
S.refused = 0

-- kinds of argument; "?" at the end lets it be missing
local KIND = {
	uid = function(v)
		return type(v) == "string" and #v <= 12 and string.match(v, "^c%d+$") ~= nil
	end,
	id = function(v)
		return type(v) == "string" and #v <= 32 and string.match(v, "^%w+$") ~= nil
	end,
	nonce = function(v)
		return type(v) == "string" and #v >= 8 and #v <= 40 and string.match(v, "^[%w%-]+$") ~= nil
	end,
	int = function(v)
		return type(v) == "number" and v == v and v % 1 == 0 and math.abs(v) < 1e9
	end,
	bool = function(v)
		return type(v) == "boolean"
	end,
	number = function(v)
		return type(v) == "number" and v == v and math.abs(v) < 1e9
	end,
}

-- rate: requests a second in the long run; burst: how many at once
function S.on(action: string, spec: { string }, run, rate: number?, burst: number?)
	assert(not handlers[action], "two handlers for " .. action)
	handlers[action] = { spec = spec, run = run, rate = rate or 4, burst = burst or 6 }
end

local function allowed(player, action: string, h): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local b = mine[action]
	local now = os.clock()
	if not b then
		b = { h.burst, now }
		mine[action] = b
	end
	b[1] = math.min(h.burst, b[1] + (now - b[2]) * h.rate)
	b[2] = now
	if b[1] < 1 then
		return false
	end
	b[1] -= 1
	return true
end

function S.handle(player, action, ...)
	local h = type(action) == "string" and handlers[action]
	if not h then
		S.refused += 1
		return false, "Unknown request."
	end
	if not allowed(player, action, h) then
		S.refused += 1
		return false, "Slow down a little."
	end
	local n = select("#", ...)
	if n > #h.spec then
		S.refused += 1
		return false, "Bad request."
	end
	local args = { ... }
	for i, kind in h.spec do
		local optional = string.sub(kind, -1) == "?"
		local check = KIND[if optional then string.sub(kind, 1, -2) else kind]
		if not (args[i] == nil and optional) and not check(args[i]) then
			S.refused += 1
			return false, "Bad request."
		end
	end
	local ok, good, result = pcall(h.run, player, table.unpack(args, 1, #h.spec))
	if not ok then
		warn("request " .. action .. ": " .. tostring(good))
		return false, "Something went wrong. Nothing was changed."
	end
	return good == true, result
end

-- how far a player stands from a point; far away if there is no body
function S.distance(player, at: Vector3): number
	local char = player.Character
	local root = char and char.PrimaryPart
	if not root then
		return math.huge
	end
	-- somebody who rides sits high up; what counts is where they would stand
	local hum = char:FindFirstChildOfClass("Humanoid")
	local up = if hum and player:GetAttribute("Riding") then math.clamp(hum.HipHeight - 2, 0, 14) else 0
	return (root.Position - Vector3.new(0, up, 0) - at).Magnitude
end

function S.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Request.OnServerInvoke = S.handle
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return S
