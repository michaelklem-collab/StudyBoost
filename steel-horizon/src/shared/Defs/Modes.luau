--!nonstrict
-- Rules for each game mode. classes = vehicle classes offered on the spawn screen.
-- bots = how many fighters a side has at least; people take the places of bots.
-- score: "strength" counts down from tickets, "points" counts up to target.
-- forward = soldiers and light vehicles may start near the front instead of on the base.
local ALL = { "jet", "heli", "tank", "ifv", "apc", "car", "boat", "infantry" }
local MAPS = { "Countryside", "Siberia", "City", "Mountains", "Airbase", "Desert", "Coast", "Forest", "Industrial" }
local M = {
	TeamDeathmatch = { name = "Team Deathmatch", desc = "Every elimination is a point. First side to sixty wins.", goal = "Eliminate the enemy", classes = ALL, target = 60, killAll = true, forward = true, time = 12 * 60, bots = 9, maps = MAPS },
	Domination = { name = "Domination", desc = "Three sectors. Each one you hold pays points, second by second.", goal = "Hold the three sectors", classes = { "heli", "tank", "ifv", "apc", "car", "boat", "infantry" }, target = 250, zones = true, pick = { "A", "C", "E" }, hold = 0.42, forward = true, time = 14 * 60, bots = 9, maps = MAPS },
	KingOfTheHill = { name = "King of the Hill", desc = "One hill, and it moves. Stand on it, and keep everybody else off.", goal = "Hold the hill", classes = { "tank", "ifv", "apc", "car", "infantry" }, target = 200, zones = true, hill = 80, hold = 1, capture = 3, forward = true, time = 14 * 60, bots = 9, maps = MAPS },
	SpawnSiege = { name = "Spawn Siege", desc = "Each side guards three generators at its spawn. Blow up theirs, save yours.", goal = "Destroy the enemy generators", classes = { "heli", "tank", "ifv", "apc", "car", "infantry" }, tickets = 100, killTicket = 0, siege = 3, forward = true, time = 16 * 60, bots = 9, maps = MAPS },
	TeamBattle = { name = "Large-Scale Battle", desc = "Everything, everywhere. First side to break the other's strength wins.", goal = "Take sectors, break their strength", classes = ALL, tickets = 400, killTicket = 6, zones = true, bleed = 0, bots = 7, maps = MAPS },
	Conquest = { name = "Conquest", desc = "Hold more sectors than the enemy to drain their tickets.", goal = "Hold more sectors than they do", classes = ALL, tickets = 500, killTicket = 3, zones = true, bleed = 1, bots = 7, maps = MAPS },
	CTF = { name = "Capture the Flag", desc = "Take the enemy standard from their forward post and bring it home.", goal = "Bring their flag to yours", classes = { "heli", "apc", "ifv", "car", "infantry" }, target = 3, flags = true, forward = true, bots = 6, maps = MAPS },
	AirSuperiority = { name = "Air Superiority", desc = "One jet and one helicopter a side, missile teams on the ground. Own the sky.", goal = "Shoot down their aircraft", classes = { "jet", "heli", "infantry" }, target = 15, killScore = 1, airStart = true, bots = 7, maps = MAPS },
	TankBattle = { name = "Tank Battle", desc = "One tank a side, fighting vehicles and tank hunters around it.", goal = "Hold sectors with armour", classes = { "tank", "ifv", "apc", "infantry" }, tickets = 250, killTicket = 6, zones = true, bleed = 1, bots = 7, maps = MAPS },
	CombinedArms = { name = "Combined Arms", desc = "Capture sectors in order, front line by front line.", goal = "Push the front line", classes = ALL, tickets = 450, killTicket = 3, zones = true, frontline = true, bleed = 1, bots = 7, maps = MAPS },
	FreeRoam = { name = "Free Roam", desc = "Open sandbox. Fly, drive and practise; no score, no clock.", goal = "Do what you like", classes = ALL, free = true, bots = 3, maps = MAPS },
}
M.ORDER = { "TeamDeathmatch", "Domination", "KingOfTheHill", "SpawnSiege", "CTF", "Conquest", "TeamBattle", "CombinedArms", "AirSuperiority", "TankBattle", "FreeRoam" }
for _, id in M.ORDER do
	M[id].id = id
end
return M
