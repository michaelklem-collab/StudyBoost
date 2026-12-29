--!nonstrict
-- Wild creatures in the meadow, the material orbs, and what players do with the creatures they
-- own: put them in the park, lock them, let them go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local WorldConfig = require(Config.WorldConfig)
local Data = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)
local C = {}

local REACH = 24 -- studs; the prompt itself shows from closer
local STAY_MIN, STAY_MAX = 90, 170
local wild = {} -- [place] = {part, id, uid, seed, taken = {[player] = true}, untilAt}
local byUid = {}
C.wild = wild
local serial = 0
local total = 0
for _, c in CreatureConfig.LIST do
	total += c.Weight or 0
end

local function pick(): string
	local x = math.random() * total
	for _, c in CreatureConfig.LIST do
		if c.Weight then
			x -= c.Weight
			if x <= 0 then
				return c.Id
			end
		end
	end
	return "Dino"
end
local function renew(i: number, id: string?)
	local w = wild[i]
	if w.uid then
		byUid[w.uid] = nil
	end
	serial += 1
	w.uid, w.id, w.seed, w.taken = serial, id or pick(), math.random(1, 97), {}
	w.untilAt = os.clock() + math.random(STAY_MIN, STAY_MAX)
	byUid[w.uid] = w
	w.part:SetAttribute("Creature", w.id)
	w.part:SetAttribute("Seed", w.seed)
	w.part:SetAttribute("Uid", w.uid) -- last: clients rebuild when this changes
end
C.renew = renew

-- first ones of their kind, encyclopedia rewards and levels are all told in one message
function C.gained(d, id: string, xp: number): { [string]: any }
	local new = d.seen[id] == 1
	local gain = xp * (if new then EconomyConfig.NEW_BONUS else 1)
	local level = Data.xp(d, gain)
	local miles
	local kinds = Data.count(d.seen)
	while EconomyConfig.MILESTONES[d.miles + 1] and kinds >= EconomyConfig.MILESTONES[d.miles + 1].at do
		d.miles += 1
		miles = EconomyConfig.MILESTONES[d.miles]
		d.coins += miles.Coins
		d.mats.Stardust += miles.Stardust
	end
	return { id = id, new = new, xp = gain, level = level, miles = miles }
end

local function catch(player, uid: number)
	local w = byUid[uid]
	if not w or w.taken[player] then
		return false, "It has already hopped away."
	end
	local at = WorldConfig.wander(w.part.Position, w.seed, workspace:GetServerTimeNow())
	if Security.distance(player, at.Position) > REACH then
		return false, "Get a little closer."
	end
	local ok, res = Data.transact(player, nil, function(d)
		if Data.count(d.creatures) >= EconomyConfig.BAG then
			return false, "Your bag is full. Fuse some or let some go."
		end
		local got = Data.give(d, w.id)
		d.stats.caught += 1
		local r = C.gained(d, w.id, EconomyConfig.CATCH_XP[CreatureConfig[w.id].Rarity])
		r.uid = got
		return true, r
	end)
	if ok then
		w.taken[player] = true
	end
	return ok, res
end

local orbs = {} -- [player] = {[index] = when it is back}
local function orb(player, i: number)
	local o = WorldConfig.ORBS[i]
	if not o then
		return false, "Bad request."
	end
	local mine = orbs[player] or {}
	orbs[player] = mine
	if os.clock() < (mine[i] or 0) or Security.distance(player, o.at) > 16 then
		return false, "Not here."
	end
	local ok = Data.transact(player, nil, function(d)
		d.mats[o.kind] += 1
		d.stats.orbs += 1
		return true
	end)
	if ok then
		mine[i] = os.clock() + EconomyConfig.ORB_WAIT
	end
	return ok, { kind = o.kind, back = EconomyConfig.ORB_WAIT }
end

-- the park
local function place(player, uid: string)
	return Data.transact(player, nil, function(d)
		if not d.creatures[uid] then
			return false, "That creature is not yours."
		end
		for _, u in d.spots do
			if u == uid then
				return false, "It already lives in your park."
			end
		end
		for i = 1, d.slots do
			if not d.spots[tostring(i)] then
				d.spots[tostring(i)] = uid
				return true, i
			end
		end
		return false, "Your park is full. Take one out or make more room."
	end)
end
local function unplace(player, uid: string)
	return Data.transact(player, nil, function(d)
		for i, u in d.spots do
			if u == uid then
				d.spots[i] = nil
				return true
			end
		end
		return false, "It is not in your park."
	end)
end
local function lock(player, uid: string, on: boolean)
	return Data.transact(player, nil, function(d)
		if not d.creatures[uid] then
			return false, "That creature is not yours."
		end
		d.creatures[uid].lock = if on then true else nil
		return true
	end)
end
local function release(player, uid: string)
	return Data.transact(player, nil, function(d)
		local c = d.creatures[uid]
		if not c then
			return false, "That creature is not yours."
		elseif c.lock then
			return false, "It is locked. Unlock it first."
		end
		Data.take(d, uid)
		local pay = EconomyConfig.RELEASE[CreatureConfig[c.id].Rarity]
		d.coins += pay
		return true, pay
	end)
end

function C.start()
	local folder = Instance.new("Folder")
	folder.Name = "Wild"
	folder.Parent = workspace
	for i, at in WorldConfig.WILD do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = "Home", Vector3.one, 1
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CFrame = CFrame.new(at)
		wild[i] = { part = p }
		renew(i)
		p:AddTag("Wild")
		p.Parent = folder
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for i, w in wild do
				if os.clock() > w.untilAt then
					renew(i)
				end
			end
		end
	end)
	Security.on("Catch", { "int" }, catch, 2, 4)
	Security.on("Orb", { "int" }, orb, 6, 12)
	Security.on("Place", { "uid" }, place)
	Security.on("Unplace", { "uid" }, unplace)
	Security.on("Lock", { "uid", "bool" }, lock)
	Security.on("Release", { "uid" }, release)
	Players.PlayerRemoving:Connect(function(player)
		orbs[player] = nil
		for _, w in wild do
			w.taken[player] = nil
		end
	end)
end

return C
