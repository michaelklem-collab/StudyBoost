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
	REBALANCE = 30, -- seconds an unfair team split may last before someone is moved
	-- Volk / Sokol are the internal keys; players only ever see RED and BLUE
	TEAMS = {
		Volk = { name = "RED", color = Color3.fromRGB(224, 62, 52), paint = { 176, 32, 30 } },
		Sokol = { name = "BLUE", color = Color3.fromRGB(62, 138, 240), paint = { 36, 84, 168 } },
	},
	RESPAWN = 6,
	ROUND_TIME = 20 * 60,
	INTERMISSION = 25,
	NET_HZ = 20,
	TREE_SEED = 4127,
	-- Sound asset ids. 0 falls back to layered engine-bundled sounds. Upload the
	-- files in /audio (see README) and paste the ids here for the full mix.
	SOUNDS = {
		jet_core = 0, jet_whine = 0, afterburner = 0, flyby = 0, rotor = 0, turbine = 0, diesel = 0, tracks = 0,
		cannon30 = 0, cannon125 = 0, missile = 0, explosion = 0, explosion_far = 0, wind = 0, rain = 0, birds = 0,
		radio_static = 0, rwr_search = 0, rwr_lock = 0, stall = 0, rifle = 0, glass = 0, sonic_boom = 0, thunder = 0,
	} :: { [string]: number },
}
return Config
