--!nonstrict
-- Rules for each game mode. classes = vehicle classes offered on the spawn screen.
-- bots = how many fighters a side has at least; people take the places of bots.
-- score: "strength" counts down from tickets, "points" counts up to target.
-- forward = soldiers and light vehicles may start near the front instead of on the base.
-- maps = theatres with vehicles; block = what is different on the small block maps (no block, no
-- block maps). solo = everybody for himself, lives = deaths a side can afford, legs = the rules
-- change during the battle and the side that wins most legs wins it all.
local Maps = require(script.Parent.Maps)
local ALL = { "jet", "heli", "tank", "ifv", "apc", "car", "boat", "infantry" }
local MAPS = { "Countryside", "Siberia", "City", "Mountains", "Airbase", "Desert", "Coast", "Forest", "Industrial" }
local M = {
	TeamDeathmatch = { name = "Team Deathmatch", desc = "Every elimination is a point. First side to sixty wins.", goal = "Eliminate the enemy", classes = ALL, target = 60, killAll = true, forward = true, time = 12 * 60, bots = 9, maps = MAPS, block = { time = 8 * 60, bots = 6 } },
	Domination = { name = "Domination", desc = "Three sectors. Each one you hold pays points, second by second.", goal = "Hold the three sectors", classes = { "heli", "tank", "ifv", "apc", "car", "boat", "infantry" }, target = 250, zones = true, pick = { "A", "C", "E" }, hold = 0.42, forward = true, time = 14 * 60, bots = 9, maps = MAPS, block = { target = 200, hold = 0.5, capture = 2.6, time = 9 * 60, bots = 6 } },
	KingOfTheHill = { name = "King of the Hill", desc = "One hill, and it moves. Stand on it, and keep everybody else off.", goal = "Hold the hill", classes = { "tank", "ifv", "apc", "car", "infantry" }, target = 200, zones = true, hill = 80, hold = 1, capture = 3, forward = true, time = 14 * 60, bots = 9, maps = MAPS, block = { target = 150, hill = 45, capture = 4, time = 8 * 60, bots = 6 } },
	SpawnSiege = { name = "Spawn Siege", desc = "Each side guards three generators at its spawn. Blow up theirs, save yours.", goal = "Destroy the enemy generators", classes = { "heli", "tank", "ifv", "apc", "car", "infantry" }, tickets = 100, killTicket = 0, siege = 3, forward = true, time = 16 * 60, bots = 9, maps = MAPS },
	TeamBattle = { name = "Large-Scale Battle", desc = "Everything, everywhere. First side to break the other's strength wins.", goal = "Take sectors, break their strength", classes = ALL, tickets = 400, killTicket = 6, zones = true, bleed = 0, bots = 7, maps = MAPS },
	Conquest = { name = "Conquest", desc = "Hold more sectors than the enemy to drain their tickets.", goal = "Hold more sectors than they do", classes = ALL, tickets = 500, killTicket = 3, zones = true, bleed = 1, bots = 7, maps = MAPS },
	CTF = { name = "Capture the Flag", desc = "Take the enemy flag from their forward post and bring it home.", goal = "Bring their flag to yours", classes = { "heli", "apc", "ifv", "car", "infantry" }, target = 3, flags = true, forward = true, bots = 6, maps = MAPS, block = { desc = "Take the enemy flag from their end and carry it home. Three wins.", time = 10 * 60, bots = 6 } },
	AirSuperiority = { name = "Air Superiority", desc = "One jet and one helicopter a side, missile teams on the ground. Own the sky.", goal = "Shoot down their aircraft", classes = { "jet", "heli", "infantry" }, target = 15, killScore = 1, airStart = true, bots = 7, maps = MAPS },
	TankBattle = { name = "Tank Battle", desc = "One tank a side, fighting vehicles and tank hunters around it.", goal = "Hold sectors with armour", classes = { "tank", "ifv", "apc", "infantry" }, tickets = 250, killTicket = 6, zones = true, bleed = 1, bots = 7, maps = MAPS },
	CombinedArms = { name = "Combined Arms", desc = "Capture sectors in order, front line by front line.", goal = "Push the front line", classes = ALL, tickets = 450, killTicket = 3, zones = true, frontline = true, bleed = 1, bots = 7, maps = MAPS },
	FreeForAll = { name = "Free for All", desc = "No teams, no friends. First fighter to twenty-five eliminations wins.", goal = "Everybody is an enemy", classes = { "infantry" }, target = 25, solo = true, killAll = true, time = 8 * 60, bots = 5, maps = {}, block = {} },
	Elimination = { name = "Elimination", desc = "Every death costs your side one of its forty lives. Last side standing wins.", goal = "Make them run out of lives", classes = { "infantry" }, tickets = 40, killTicket = 1, lives = true, time = 8 * 60, bots = 5, maps = {}, block = {} },
	Rotation = { name = "Rotation", desc = "The rules change every ninety seconds. Win three rounds to win the battle.", goal = "Win three rounds", classes = { "infantry" }, legs = { "TeamDeathmatch", "KingOfTheHill", "Domination" }, leg = 90, wins = 3, time = 12 * 60, bots = 6, maps = {}, block = {} },
	FreeRoam = { name = "Free Roam", desc = "Open sandbox. Fly, drive and practise; no score, no clock.", goal = "Do what you like", classes = ALL, free = true, bots = 3, maps = MAPS },
}
M.ORDER = { "TeamDeathmatch", "FreeForAll", "CTF", "Domination", "Elimination", "KingOfTheHill", "Rotation", "SpawnSiege", "Conquest", "TeamBattle", "CombinedArms", "AirSuperiority", "TankBattle", "FreeRoam" }
local COLOR = { TeamDeathmatch = Color3.fromRGB(196, 48, 74), Domination = Color3.fromRGB(58, 112, 204), KingOfTheHill = Color3.fromRGB(206, 154, 24), SpawnSiege = Color3.fromRGB(196, 92, 34), Conquest = Color3.fromRGB(226, 142, 36), TeamBattle = Color3.fromRGB(204, 62, 58), CombinedArms = Color3.fromRGB(128, 92, 196), AirSuperiority = Color3.fromRGB(46, 142, 214), TankBattle = Color3.fromRGB(104, 138, 58), CTF = Color3.fromRGB(214, 84, 146), FreeRoam = Color3.fromRGB(38, 158, 138), FreeForAll = Color3.fromRGB(222, 118, 30), Elimination = Color3.fromRGB(116, 60, 176), Rotation = Color3.fromRGB(30, 148, 168) }
for _, id in M.ORDER do
	local d = M[id]
	d.id, d.color = id, COLOR[id]
	if d.block then -- block maps first, then the big theatres
		local list = table.clone(Maps.ARENAS)
		table.move(d.maps, 1, #d.maps, #list + 1, list)
		d.maps = list
	end
end

local made = {}
-- The rules of a mode as they are on this map. leg = which part of a Rotation battle is on.
function M.on(modeId: string, mapId: string?, leg: number?): any
	local d = M[modeId]
	local map = mapId and Maps[mapId]
	if not d or not map or not map.voxel then
		return d
	end
	local key = modeId .. "/" .. (leg or 0)
	if not made[key] then
		local m = table.clone(d)
		for k, v in d.block or {} do
			m[k] = v
		end
		m.classes, m.forward, m.arena, m.respawn = { "infantry" }, false, true, 3
		if m.legs and leg then
			local part = M.on(m.legs[(leg - 1) % #m.legs + 1], mapId)
			for _, k in { "killAll", "zones", "pick", "hold", "hill", "capture" } do
				m[k] = part[k]
			end
			m.part, m.goal = part.name, part.goal
			if m.hill then
				m.hill = 1e6 -- one round, one hill
			end
		end
		made[key] = m
	end
	return made[key]
end
return M
