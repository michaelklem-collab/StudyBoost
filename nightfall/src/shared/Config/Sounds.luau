--!strict
-- Every sound in the game. All of these are from the two professional libraries Roblox
-- licenses for everyone's use (Pro Sound Effects and APM Music's "Horror Tools").
-- tools/check_sounds.py asks Roblox whether each one still exists.
--
-- A list of ids means "any of these", so nothing sounds the same twice running.

export type Sound = { ids: { number }, volume: number, speed: number?, near: number?, far: number?, bus: string? }

local function s(ids: { number }, volume: number, extra: any?): Sound
	local sound = extra or {}
	sound.ids, sound.volume = ids, volume
	return sound
end

local Sounds = {}

Sounds.effects = {
	-- Feet, by what is under them.
	step_tile = s({ 9114523345, 9114523358, 9114523629 }, 0.32, { speed = 1.15, far = 60 }),
	step_concrete = s({ 9114523345, 9114523358, 9114523629 }, 0.34, { speed = 0.95, far = 60 }),
	step_carpet = s({ 9120880314, 9120880067 }, 0.24, { speed = 0.9, far = 45 }),
	step_wood = s({ 9120880314, 9120880067 }, 0.4, { speed = 1.2, far = 60 }),
	step_metal = s({ 9125818616, 9125818607 }, 0.3, { speed = 1.1, far = 70 }),
	step_wet = s({ 9120609652 }, 0.24, { speed = 1.5, far = 65 }),
	step_water = s({ 9120609628, 9120609739 }, 0.3, { speed = 1.2, far = 80 }),
	step_dirt = s({ 9118686201, 9118687051 }, 0.22, { speed = 1, far = 50 }),
	breath_out = s({ 9113586144, 9113586280, 9113585946 }, 0.3),
	breath_scared = s({ 9125572450, 9125572759, 9114554949 }, 0.35),
	heartbeat = s({ 9043365727 }, 0.6),

	-- Doors.
	door_wood = s({ 9120838961, 9120838740 }, 0.5, { far = 90 }),
	door_steel = s({ 9116744611, 9116744819 }, 0.5, { far = 110 }),
	door_shut = s({ 9120371080, 9120370893 }, 0.6, { speed = 0.8, far = 130 }),
	door_slam = s({ 1837829565, 1837829564 }, 0.9, { far = 180 }),
	door_locked = s({ 9117917872 }, 0.45, { far = 60 }),
	door_long = s({ 9114145395, 9114145202, 9114144737 }, 0.6, { far = 130, speed = 0.85 }),
	shutter = s({ 9119208034 }, 0.7, { far = 140 }),
	knock = s({ 9114140374, 9114140342, 9114140663 }, 0.8, { far = 110 }),

	-- Things you do.
	click = s({ 9114480271, 9114480269, 9114479857 }, 0.4, { far = 40 }),
	switch = s({ 9120484192, 9116284750 }, 0.6, { far = 60 }),
	paper = s({ 9125722074, 9125557068, 9117230665 }, 0.5, { far = 40 }),
	button = s({ 9119716019, 9114213410 }, 0.4, { far = 40 }),
	beep = s({ 9113939212 }, 0.4, { far = 50 }),
	wrong = s({ 9113085801 }, 0.5, { far = 90 }),
	right = s({ 9113399926 }, 0.4, { far = 60 }),
	locker = s({ 9119633070, 9119634456 }, 0.6, { far = 80 }),
	fuse = s({ 9119727134 }, 0.8, { far = 90 }),
	valve = s({ 9116893799 }, 0.6, { far = 110, speed = 0.8 }),
	bell = s({ 9114132738 }, 0.5, { far = 120, speed = 1.4 }),
	phone = s({ 9117304268 }, 0.7, { far = 160 }),
	phone_up = s({ 9114213410 }, 0.4, { far = 30 }),
	bed = s({ 9113822517 }, 0.6),

	-- The building.
	light_die = s({ 9114592716, 9114591862 }, 0.5, { far = 90 }),
	light_buzz = s({ 9117070094 }, 0.35, { far = 50 }),
	power_up = s({ 9114583503 }, 0.9, { far = 300 }),
	power_down = s({ 9117870051, 9117870876 }, 0.9, { far = 300 }),
	groan = s({ 9116638731, 9116637795, 9116636395 }, 0.6, { far = 240 }),
	bang = s({ 9114225758, 9114225400 }, 0.7, { far = 260 }),
	bang_near = s({ 9125661443, 9116844094 }, 1, { far = 160 }),
	drip = s({ 9126190341, 9126190492, 9126190343 }, 0.35, { far = 60 }),
	elevator = s({ 9114533164 }, 0.8, { far = 200 }),
	elevator_far = s({ 9114307787 }, 0.7, { far = 260 }),
	generator = s({ 9114583250 }, 0.8, { far = 200 }),
	water_down = s({ 9120357771 }, 0.8, { far = 260 }),
	static = s({ 9118028719, 9118028731 }, 0.5, { far = 80 }),
	radio_burst = s({ 9117158538, 9117800976 }, 0.4, { far = 70 }),
	tuning = s({ 9117158796 }, 0.4),
	tape_on = s({ 9119716019 }, 0.6),
	shutter_snap = s({ 9113678359 }, 0.5),
	siren = s({ 9119662919 }, 0.7, { far = 400 }),
	rock = s({ 9126008414 }, 0.7, { far = 400 }),
	chime = s({ 9113816347 }, 0.6, { far = 300 }),

	-- Things that aren't you.
	whisper = s({ 9043347012, 9043347151, 9043347150, 9043347318, 9043347329, 9043347708 }, 0.5, { far = 60, bus = "voice" }),
	whisper_long = s({ 9043347008, 9043347334, 9043347465 }, 0.4, { far = 90, bus = "voice" }),
	giggle = s({ 9113785260, 9113785343, 9113785443 }, 0.45, { far = 140, bus = "voice" }),
	far_scream = s({ 9043345438, 9043346123 }, 0.35, { far = 400, speed = 0.82, bus = "voice" }),
	sob = s({ 9113580140 }, 0.4, { far = 120, bus = "voice" }),
	voice_man = s({ 9116449964 }, 0.5, { far = 90, bus = "voice" }),
	drag = s({ 9113464705 }, 0.5, { far = 140 }),
	scratch = s({ 9118746991 }, 0.6, { far = 90 }),
	bones = s({ 9113542363, 9113546532, 9113542386, 9119559518 }, 0.6, { far = 90 }),
	crawl = s({ 9113702079, 9113702330, 9113702060 }, 0.6, { far = 100 }),
	vent_bang = s({ 9116844094, 9125661443 }, 0.8, { far = 170 }),
	crawler_breath = s({ 9113984056, 9113984054, 9113983944 }, 0.8, { far = 90, bus = "voice" }),
	crawler_shriek = s({ 9125474518, 9125474863 }, 0.9, { far = 200, bus = "voice" }),
	mimic_hiss = s({ 9113115842 }, 0.5, { far = 60 }),
	servo = s({ 9119009250, 9119009749 }, 0.4, { far = 60 }),
	hush = s({ 9043345004 }, 0.6),

	-- For when it happens. These go through their own volume setting.
	scream_watcher = s({ 9043345732, 9043345728 }, 1.2, { bus = "scare" }),
	scream_crawler = s({ 9043346594, 9113985848 }, 1.2, { bus = "scare" }),
	scream_mimic = s({ 9043182627, 9043346336 }, 1.2, { bus = "scare" }),
	scream_silent = s({ 1837829899 }, 1.3, { bus = "scare" }), -- a boom, and no voice at all
	scream_friend = s({ 9043346345, 9041754040 }, 1.2, { bus = "scare" }),
	sting = s({ 9041752524, 1835336279, 1835336278 }, 0.9, { bus = "scare" }),
	sting_soft = s({ 9043355561, 9043355570, 9043355829 }, 0.8, { bus = "scare" }),
	boom = s({ 1837830050, 1837830084, 1837830071 }, 0.9, { bus = "scare" }),
	riser = s({ 9043337370 }, 0.7, { bus = "scare" }),
	breath_close = s({ 9114571444, 9114571779, 9114571386 }, 0.9, { far = 40, bus = "scare" }),
	growl = s({ 9114628321, 9114628620, 9114628818 }, 0.6, { far = 120, bus = "voice" }),
	scrape = s({ 9113453649, 9113453797, 9113453642 }, 0.5, { far = 120 }),

	-- Prop guns. Blanks, but loud, so they go through "sudden sounds" too.
	gun_draw = s({ 9114701864, 9114702107 }, 0.4, { far = 40 }),
	gun_pump = s({ 9116357383, 9116357355 }, 0.5, { far = 60 }),
	gun_pistol = s({ 9119295298, 9119296189, 9119295983 }, 0.9, { far = 260, near = 12, bus = "scare" }),
	gun_shotgun = s({ 9112912191, 9112913354 }, 1.1, { far = 300, near = 14, bus = "scare" }),
	gun_pop = s({ 9113263454 }, 0.7, { far = 80, bus = "scare" }),
	gun_flag = s({ 9117241274, 9117240797, 9117241711 }, 0.4, { far = 90 }),

	-- The interface.
	ui_move = s({ 9114480109 }, 0.16, { speed = 1.6 }),
	ui_pick = s({ 9119716019 }, 0.3),
	ui_back = s({ 9114214517 }, 0.25),
	found = s({ 9043355925 }, 0.6),
	goal = s({ 1837829443 }, 0.25, { speed = 0.8 }),
} :: { [string]: Sound }

-- What plays underneath, all the time, at 2D volume. `tone` is the room; `music` is mood.
Sounds.beds = {
	menu = { tone = 9118033647, toneVolume = 0.35, music = 9043359699, musicVolume = 0.35 },
	layby = { tone = 9112764040, toneVolume = 0.18, music = 1840493222, musicVolume = 0.16 },
	yard = { tone = 9114574159, toneVolume = 0.3, music = 9043359885, musicVolume = 0.25 },
	entrance = { tone = 9125446564, toneVolume = 0.22, music = 9043359707, musicVolume = 0.3 },
	labs = { tone = 9125446543, toneVolume = 0.25, music = 9043360237, musicVolume = 0.24 },
	tunnels = { tone = 9125351901, toneVolume = 0.4, music = 1843770413, musicVolume = 0.26 },
	radio = { tone = 9112775375, toneVolume = 0.35, music = 1843721367, musicVolume = 0.24 },
	source = { tone = 9113731969, toneVolume = 0.45, music = 9043359699, musicVolume = 0.3 },
	night = { tone = 9125446564, toneVolume = 0.14, music = 1840493191, musicVolume = 0.24 },
	nightnow = { tone = 9112775416, toneVolume = 0.35, music = 9043361095, musicVolume = 0.2 },
	chase = { tone = 9125351901, toneVolume = 0.3, music = 9043360918, musicVolume = 0.5 },
	dawn = { tone = 9116970135, toneVolume = 0.35, music = 9114791988, musicVolume = 0.3 },
	safe = { tone = 9125446326, toneVolume = 0.16, music = 139053896078359, musicVolume = 0.12 },
} :: { [string]: { tone: number, toneVolume: number, music: number, musicVolume: number } }

return Sounds
