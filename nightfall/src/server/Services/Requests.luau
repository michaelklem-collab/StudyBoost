--!strict
-- The door between clients and the server. Nothing a client sends is trusted: types,
-- ranges, ownership and rate are all checked here or by whoever is asked.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Goals = require(Shared.Config.Goals)
local Data = require(script.Parent.Data)
local Crews = require(script.Parent.Crews)
local Halt = require(script.Parent.Halt)
local Progress = require(script.Parent.Progress)
local Store = require(script.Parent.Store)
local Tricks = require(script.Parent.Tricks)

local Requests = {}

-- Each player gets a bucket that refills steadily.
local buckets: { [Player]: { left: number, at: number } } = {}
local function allowed(player: Player, cost: number): boolean
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { left = 30, at = now }
		buckets[player] = bucket
	end
	bucket.left = math.min(30, bucket.left + (now - bucket.at) * 14)
	bucket.at = now
	if bucket.left < cost then
		return false
	end
	bucket.left -= cost
	return true
end

local ranges: { [string]: { number } } = {
	music = { 0, 1 },
	effects = { 0, 1 },
	voices = { 0, 1 },
	scares = { 0, 1 },
	look = { 0.1, 1 },
	gamma = { 0, 1 },
	intensity = { 0, 2, 1 },
	subtitles = { 0, 2, 1 },
	quality = { 0, 3, 1 },
}
local switches = { flashes = true, shake = true, bob = true, pranks = true }

local function setting(player: Player, name: any, value: any): boolean
	local profile = Data.get(player)
	if not profile or type(name) ~= "string" then
		return false
	end
	local range = ranges[name]
	if range and type(value) == "number" and value == value then
		local v = math.clamp(value, range[1], range[2])
		profile.settings[name] = if range[3] then math.round(v) else math.round(v * 100) / 100
		return true
	elseif switches[name] and type(value) == "boolean" then
		profile.settings[name] = value
		return true
	end
	return false
end

local function equip(player: Player, id: any): boolean
	local profile = Data.get(player)
	local item = if type(id) == "string" then Goals.cosmeticById[id] else nil
	if not profile or not item or not profile.owned[id] then
		return false
	end
	if item.kind == "beam" then
		profile.beam = id
		player:SetAttribute("Beam", id)
	else
		profile.badge = id
		player:SetAttribute("Badge", id)
	end
	Data.push(player, "beam", "badge")
	return true
end

function Requests.start()
	local function handle(name: string, cost: number, fn: (Player, ...any) -> ...any)
		Net.request(name).OnServerInvoke = function(player: Player, ...)
			if not Data.get(player) or not allowed(player, cost) then
				return false, "Slow down a moment."
			end
			return fn(player, ...)
		end
	end
	handle("Start", 6, function(player, chapter, challenges)
		if type(chapter) ~= "number" or chapter % 1 ~= 0 or chapter < 1 or chapter > 7 then
			return false
		end
		return Halt.depart(player, chapter, challenges)
	end)
	handle("JoinCrew", 3, function(player, id)
		if type(id) ~= "number" then
			return false
		end
		return Crews.join(player, id)
	end)
	handle("LeaveCrew", 3, function(player)
		local crew = Crews.of(player)
		if crew and not crew.run then
			Crews.leave(player)
		end
		return true
	end)
	handle("LeaveRun", 3, function(player)
		Crews.quit(player)
		return true
	end)
	handle("Answer", 1, function(player, id, value)
		local run = Crews.runOf(player)
		if not run or type(id) ~= "string" then
			return false
		end
		return run:answer(player, id, value)
	end)
	handle("SetSetting", 0.5, setting)
	handle("Equip", 1, equip)
	handle("Buy", 3, Store.buy)
	handle("Scream", 2, Tricks.scream)
	handle("Draw", 1, Tricks.draw)
	handle("Board", 3, function(_player, chapter)
		if type(chapter) ~= "number" or chapter % 1 ~= 0 or chapter < 1 or chapter > 7 then
			return {}
		end
		return Progress.board(chapter)
	end)

	Net.event("Torch").OnServerEvent:Connect(function(player, on)
		local run = Crews.runOf(player)
		local lit = on == true and not (run and run.challenges.blackout)
		player:SetAttribute("Torch", lit)
		local member = run and run.members[player]
		if member then
			member.torch = lit
		end
	end)
	Net.event("Unhide").OnServerEvent:Connect(function(player)
		local run = Crews.runOf(player)
		if run then
			run:unhide(player)
		end
	end)
	Net.unreliable("Look").OnServerEvent:Connect(function(player, pitch)
		if type(pitch) == "number" and pitch == pitch then
			local p = math.round(math.clamp(pitch, -1.5, 1.5) * 20) / 20
			if player:GetAttribute("Pitch") ~= p then
				player:SetAttribute("Pitch", p)
			end
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Requests
