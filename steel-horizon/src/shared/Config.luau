--!strict
-- Global tuning. Distances are studs, model geometry is metres * STUDS_PER_M.
local Config = {
	TITLE = "STEEL HORIZON",
	STUDS_PER_M = 3,
	KMH = 3, -- displayed km/h per stud/s (the world is speed-compressed, not the instruments)
	AIR_GRAVITY = 20, -- effective gravity on aircraft; 1 "g" on the G-meter
	GRAVITY = 90, -- workspace gravity for infantry and ground vehicles
	RHO_SCALE = 6500, -- altitude over which air density falls by 1/e
	CEILING = 4200,
	SOUND_SPEED = 420, -- studs/s, Mach 1
	MAP_HALF = 2560, -- terrain half extent
	AIR_LIMIT = 4200, -- beyond this pilots are turned back
	LOBBY = Vector3.new(0, 4000, 14000), -- centre of the briefing hall floor
	MODE_SWITCH = 10, -- seconds of warning before most players' choice of mode replaces a running battle
	REBALANCE = 30, -- seconds an unfair team split may last before someone is moved
	-- Volk / Sokol are the internal keys; players only ever see RED and BLUE
	TEAMS = {
		Volk = { name = "RED", color = Color3.fromRGB(224, 62, 52), paint = { 176, 32, 30 } },
		Sokol = { name = "BLUE", color = Color3.fromRGB(62, 138, 240), paint = { 36, 84, 168 } },
	},
	TEAM_SIZE = 15, -- players a side, never more (set the server size to 30 on Roblox)
	SHIELD = 4, -- seconds a fresh soldier cannot be hurt; firing ends it
	RESPAWN = 6,
	-- Roblox usernames (small letters) that may use every vehicle and soldier for free.
	-- Everybody else plays for them or buys them, whoever made the game included.
	FREE_ACCESS = { michaplay15 = true } :: { [string]: boolean },
	-- how many of each a team may have on the field at once; what is not listed is unlimited
	LIMIT = { jet = 1, heli = 1, tank = 1, boat = 1 } :: { [string]: number },
	ABANDONED = 20, -- seconds after which an empty one no longer keeps its place
	LEFT_FOR = 180, -- but its driver may fight on foot close by for this long
	RESTOCK = 10, -- seconds until the next one stands ready on the base
	RESERVED = 45, -- seconds a vehicle chosen on the deploy screen waits for that player
	ROUND_TIME = 20 * 60,
	FIRST = { "TeamDeathmatch", "CityWarfare" }, -- the first battle of a new server
	COUNTDOWN = 6, -- seconds everybody stands ready before a battle on a block map begins
	-- Published game: public servers are lobbies, battles run in servers of their own (server/Matchmaker).
	-- false: hall and battle share one server, as they do in Studio.
	MATCHMAKING = true,
	INTERMISSION = 25,
	NET_HZ = 20,
	TREE_SEED = 4127,
	-- Sound asset ids. 0 falls back to layered engine-bundled sounds. Upload the
	-- files in /audio (see README) and paste the ids here for the full mix.
	SOUNDS = {
		jet_core = 0, jet_whine = 0, afterburner = 0, flyby = 0, rotor = 0, turbine = 0, diesel = 0, tracks = 0,
		cannon30 = 0, cannon125 = 0, missile = 0, explosion = 0, explosion_far = 0, wind = 0, rain = 0, birds = 0,
		radio_static = 0, rwr_search = 0, rwr_lock = 0, stall = 0, rifle = 0, glass = 0, sonic_boom = 0, thunder = 0,
		step = 0, land = 0, jump = 0, slide = 0, mag_out = 0, mag_in = 0, bolt = 0, shell = 0, pump = 0, click = 0,
		hit = 0, kill = 0, headshot = 0, spawn = 0, count = 0, capture = 0, block = 0, reward = 0,
		music_menu = 0, music_battle = 0, music_final = 0, music_victory = 0, music_defeat = 0,
	} :: { [string]: number },
}
-- In Free for All every fighter is a side of his own: "Solo_" and his number.
local SOLO = { name = "SOLO", color = Color3.fromRGB(255, 178, 46), paint = { 200, 130, 30 } }
setmetatable(Config.TEAMS :: any, {
	__index = function(_, side)
		return if type(side) == "string" and string.sub(side, 1, 5) == "Solo_" then SOLO else nil
	end,
})
return Config
