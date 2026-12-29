--!nonstrict
-- Rules for each game mode. classes = vehicle classes offered on the spawn screen.
-- bots = how many fighters a side has at least; people take the places of bots.
local ALL = { "jet", "heli", "tank", "ifv", "apc", "car", "boat", "infantry" }
local M = {
	TeamBattle = { name = "Large-Scale Battle", desc = "Everything, everywhere. First side to break the other's strength wins.", classes = ALL, tickets = 400, killTicket = 6, zones = true, bleed = 0, bots = 7, maps = { "Countryside", "Siberia", "Mountains", "Desert", "Coast", "City", "Airbase" } },
	Conquest = { name = "Conquest", desc = "Hold more sectors than the enemy to drain their tickets.", classes = ALL, tickets = 500, killTicket = 3, zones = true, bleed = 1, bots = 7, maps = { "Countryside", "Siberia", "City", "Mountains", "Airbase", "Desert", "Coast" } },
	CTF = { name = "Capture the Flag", desc = "Take the enemy standard from their forward post and bring it home.", classes = { "heli", "apc", "ifv", "car", "infantry" }, target = 3, flags = true, bots = 6, maps = { "City", "Countryside", "Desert", "Siberia" } },
	AirSuperiority = { name = "Air Superiority", desc = "One jet and one helicopter a side, missile teams on the ground. Own the sky.", classes = { "jet", "heli", "infantry" }, target = 15, killScore = 1, airStart = true, bots = 7, maps = { "Mountains", "Coast", "Airbase", "Siberia" } },
	TankBattle = { name = "Tank Battle", desc = "One tank a side, fighting vehicles and tank hunters around it.", classes = { "tank", "ifv", "apc", "infantry" }, tickets = 250, killTicket = 6, zones = true, bleed = 1, bots = 7, maps = { "Countryside", "Desert", "City", "Siberia" } },
	CombinedArms = { name = "Combined Arms", desc = "Capture sectors in order, front line by front line.", classes = ALL, tickets = 450, killTicket = 3, zones = true, frontline = true, bleed = 1, bots = 7, maps = { "Countryside", "Siberia", "Airbase", "Coast", "City" } },
	FreeRoam = { name = "Free Roam", desc = "Open sandbox. Fly, drive and practise; no score, no clock.", classes = ALL, free = true, bots = 3, maps = { "Airbase", "Countryside", "Mountains", "Coast", "Desert", "Siberia", "City" } },
}
M.ORDER = { "Conquest", "TeamBattle", "CombinedArms", "AirSuperiority", "TankBattle", "CTF", "FreeRoam" }
for _, id in M.ORDER do
	M[id].id = id
end
return M
