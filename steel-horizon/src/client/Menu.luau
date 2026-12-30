--!nonstrict
-- Every full-screen interface: loading, deploy, tactical map, scoreboard, results, vote,
-- settings, field manual and the private-server console.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Defs = require(Shared.Defs.Vehicles)
local WDefs = require(Shared.Defs.Weapons)
local Modes = require(Shared.Defs.Modes)
local Maps = require(Shared.Defs.Maps)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local TacMap = require(script.Parent.TacMap)
local Showroom = require(script.Parent.Showroom)
local Settings = require(script.Parent.Settings)
local Controls = require(script.Parent.Controls)
local Factory = require(script.Parent.Factory)
local Wallet = require(script.Parent.Wallet)
local Audio = require(script.Parent.Audio)
local Armory = require(script.Parent.Armory)
local Victory = require(script.Parent.Victory)
local Fallen = require(script.Parent.Fallen)
local Progress = require(Shared.Defs.Progress)
local Career = require(script.Parent.Career)
local Shop = require(Shared.Defs.Shop)
local Gear = require(Shared.Defs.Gear)
local M = {}
local me = Players.LocalPlayer
local match = ReplicatedStorage:WaitForChild("Match")
local make, text, button = Ui.make, Ui.text, Ui.button
local INK, PANEL, LINE, BONE, DIM, AMBER, RED = Ui.INK, Ui.PANEL, Ui.LINE, Ui.BONE, Ui.DIM, Ui.AMBER, Ui.RED
local compact = Ui.touch
local PX = if compact then 22 else 52

M.modal = nil -- close function of the open window
M.deploying = false
M.wasEnding = false
M.voting, M.votingMap = false, false
M.lastClass = nil :: string?
M.scores = nil :: any
M.choosePoint = nil :: any
M.requestDeploy = nil :: any
M.notice = nil :: any
M.changed = function() end -- settings or buttons changed: Main.client stores them
local gui, stage = Ui.screen("Menu", 10)

local function closeModal()
	if M.modal then
		local f = M.modal
		M.modal = nil
		f()
	end
end
local function window(title, w, h)
	closeModal()
	local body, close = Ui.modal(stage, title, w, h, function()
		M.modal = nil
	end)
	M.modal = close
	return body, close
end
Career.window = window
M.career = Career.open

local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", s // 60, s % 60)
end
local function left(attr): number
	return (match:GetAttribute(attr) or 0) - workspace:GetServerTimeNow()
end

-- settings -----------------------------------------------------------------------------
local function row(body, label: string, note: string?)
	local r = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 46), ZIndex = 52, Parent = body })
	text({ Text = label, TextSize = 18, Size = UDim2.new(0.55, 0, 0, if note then 26 else 46), ZIndex = 52, Parent = r })
	if note then
		text({ Text = note, TextSize = 13, TextColor3 = DIM, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(0.6, 0, 0, 18), ZIndex = 52, Parent = r })
	end
	make("Frame", { BackgroundColor3 = LINE, BackgroundTransparency = 0.5, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), ZIndex = 52, Parent = r })
	return r
end
local function stepper(body, label, note, get, change)
	local r = row(body, label, note)
	local v = text({ Text = get(), FontFace = Ui.BOLD, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0), Size = UDim2.fromOffset(120, 32), ZIndex = 52, Parent = r })
	for i, s in { "-", "+" } do
		button({ Text = s, TextSize = 22, BackgroundColor3 = LINE, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if i == 1 then -164 else 0, 0.5, 0), Size = UDim2.fromOffset(36, 32), ZIndex = 53, Parent = r }, function()
			change(if i == 1 then -1 else 1)
			v.Text = get()
		end)
	end
	return function() -- something else has changed it
		v.Text = get()
	end
end
local function toggle(body, label, note, key)
	local r = row(body, label, note)
	local b
	local function show()
		local on = Settings.get(key)
		b.Text = if on then "ON" else "OFF"
		b.TextColor3 = if on then INK else DIM
		b.BackgroundColor3 = if on then AMBER else LINE
	end
	b = button({ Text = "", TextSize = 15, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(72, 32), ZIndex = 53, Parent = r }, function()
		Settings.set(key, not Settings.get(key))
		show()
	end)
	show()
end
local function range(body, label, note, key, lo, hi, step, fmt)
	stepper(body, label, note, function()
		return string.format(fmt, Settings.get(key) * (if fmt == "%d%%" then 100 else 1))
	end, function(d)
		Settings.set(key, math.clamp(math.floor((Settings.get(key) + d * step) / step + 0.5) * step, lo, hi))
	end)
end

-- every action with its key and its controller button; click one, then press the new one
function M.keys()
	local body = window("Buttons", 760, 720)
	local waiting = nil
	local cells = {}
	local function show()
		for name, c in cells do
			for i = 1, 2 do
				local on = waiting ~= nil and waiting[1] == name and waiting[2] == i
				local fixed = i == 1 and Controls.keyName(Controls.BINDS[name][1]) == "Mouse"
				c[i].Text = if on then "PRESS..." elseif fixed then "Mouse" else Controls.keyName(Controls.BINDS[name][i])
				c[i].BackgroundColor3, c[i].TextColor3 = if on then AMBER else LINE, if on then INK else BONE
			end
		end
	end
	local function wait(name: string, i: number)
		if i == 1 and Controls.keyName(Controls.BINDS[name][1]) == "Mouse" then
			return -- firing and aiming stay on the mouse
		end
		waiting = { name, i }
		show()
		Controls.capture = function(k)
			if k ~= Enum.KeyCode.Escape and not Controls.rebind(name, i, k) then
				M.notice("That one cannot be used here.")
			end
			waiting = nil
			show()
			M.changed()
		end
	end
	text({ Text = "Click a button, then press the new one. Escape cancels. Moving and jumping stay where they are.", TextWrapped = true, TextSize = 16, TextColor3 = DIM, Size = UDim2.new(1, -14, 0, 28), ZIndex = 52, Parent = body })
	local h = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 24), ZIndex = 52, Parent = body })
	for i, n in { "KEYBOARD", "CONTROLLER" } do
		text({ Text = n, FontFace = Ui.BOLD, TextSize = 15, TextColor3 = AMBER, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(1, -330 + (i - 1) * 168, 0, 0), Size = UDim2.fromOffset(160, 24), ZIndex = 52, Parent = h })
	end
	for _, e in Controls.NAMES do
		local rr = row(body, e[2])
		cells[e[1]] = {}
		for i = 1, 2 do
			cells[e[1]][i] = button({ Name = "Bind" .. e[1] .. i, Text = "", TextSize = 16, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -330 + (i - 1) * 168, 0.5, 0), Size = UDim2.fromOffset(160, 32), ZIndex = 53, Parent = rr }, function()
				wait(e[1], i)
			end)
		end
	end
	button({ Text = "BACK TO THE STANDARD BUTTONS", TextSize = 16, BackgroundColor3 = LINE, Size = UDim2.new(1, -14, 0, 40), ZIndex = 53, Parent = body }, function()
		Controls.load(nil)
		show()
		M.changed()
	end)
	show()
	local close = M.modal
	M.modal = function()
		Controls.capture = nil
		close()
	end
end

function M.settings()
	local body = window("Settings", 640, 640)
	toggle(body, "Automatic graphics", "Turns graphics down by itself if the game lags", "auto")
	stepper(body, "Graphics quality", "Textures, trees, shadows, effects", function()
		return Settings.q().name
	end, function(d)
		Settings.set("auto", false)
		Settings.set("quality", math.clamp(Settings.get("quality") + d, 1, #Settings.PRESETS))
	end)
	range(body, "Look sensitivity", nil, "sensitivity", 0.2, 3, 0.1, "%.1f")
	range(body, "Field of view", nil, "fov", 55, 95, 5, "%d")
	range(body, "HUD size", nil, "hudScale", 0.6, 1.5, 0.1, "%.1f")
	range(body, "Volume", nil, "volume", 0, 1, 0.1, "%d%%")
	range(body, "Music", nil, "music", 0, 1, 0.1, "%d%%")
	local keys = row(body, "Buttons", "Change every key and every controller button")
	button({ Text = "CHANGE", TextSize = 15, TextColor3 = INK, BackgroundColor3 = AMBER, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(110, 32), ZIndex = 53, Parent = keys }, M.keys)
	toggle(body, "Invert pitch", "Pull back to climb, for stick and mouse", "invertY")
	toggle(body, "Radio static", "Click and hiss under command messages", "radio")
	toggle(body, "Camera shake", nil, "shake")
	toggle(body, "View moves with your steps", nil, "bob")
	toggle(body, "Outlines", "Dark edges round vehicles and soldiers, as in a drawing", "outlines")
	toggle(body, "Comic words", "BOOM and KAPOW over explosions", "comic")
end

local MANUAL = {
	{ "YOUR BASE", { { "Vehicles", "One of each class stands ready on your base. Follow the green arrows" }, { "E", "Get in beside it, and get out again wherever you like" }, { "On foot", "You keep your guns: get out, fight, and climb back in" }, { "Better ones", "Choose one on the deploy screen. It is brought out and you start right beside it" }, { "Taken?", "The next one comes when it is destroyed or left behind" } } },
	{ "JETS", { { "Mouse", "Point where you want to fly" }, { "W A S D", "Override pitch and roll" }, { "Q  E", "Rudder" }, { "Shift  Ctrl", "Throttle; past the gate lights the afterburner" }, { "LMB", "Cannon" }, { "Space", "Launch or drop selected store" }, { "1-5  Z", "Select store" }, { "G  H  B", "Landing gear, flaps, airbrake and wheel brakes" }, { "T", "Hold a laser point (guided bombs, Kh-29)" }, { "F", "Flares" }, { "N", "Turn the G limiter off. Post-stall is yours to manage" } } },
	{ "HELICOPTERS", { { "Mouse", "Heading and nose attitude" }, { "W A S D", "Cyclic: lean to move" }, { "Shift  Ctrl", "Collective: climb and descend" }, { "LMB", "Chin gun" }, { "Space", "Rockets, or guided missile: keep the aim point on target" }, { "I", "Engines" } } },
	{ "ARMOUR", { { "W A S D", "Drive. Neutral steer on the spot when stationary" }, { "Mouse", "Turret follows, at the speed of its real traverse" }, { "RMB or V", "Gunner's sight; wheel changes magnification" }, { "LMB", "Fire" }, { "1-4", "Select weapon" }, { "Space", "Brake" }, { "F", "Smoke" } } },
	{ "BOATS", { { "W A S D", "Drive and steer; a boat only turns well while it is moving" }, { "Mouse", "Guns follow" }, { "LMB", "Fire" }, { "1-4", "Guns, missiles, torpedoes" }, { "Space", "Slow down" }, { "Harbour", "Stop at your own jetties for repairs and ammunition" } } },
	{ "ON FOOT", { { "LMB  RMB", "Fire, aim" }, { "R", "Reload" }, { "1  2  3", "Main weapon, launcher, pistol" }, { "4", "Hammer" }, { "E or G", "Throw a grenade, or set off your charges" }, { "H", "Throw smoke" }, { "F", "Melee attack" }, { "T", "Emotes: T again or a number chooses one" }, { "K", "Call a killstreak reward" }, { "Stinger, Igla", "Aim at an aircraft, wait for LOCKED, then fire" }, { "Javelin", "The same, against vehicles on the ground" }, { "Shift", "Sprint" }, { "C or Ctrl", "Block maps: crouch. While sprinting: slide" }, { "Space", "Jump. Crouched you shoot straightest, in the air worst" }, { "Reloading", "Shotguns load shell by shell: fire whenever you like" }, { "Switching", "Changing weapons stops a reload" }, { "E", "Beside a friendly vehicle: get in. Inside: get out" } } },
	{ "BLOCK MAPS", { { "Five of them", "City Warfare, Desert Fortress, Snow Base, Industrial Warzone, Island Battle" }, { "Every block", "can be shot away: make a window, a door, or a hole under somebody" }, { "Coming back", "You are back after three seconds. A shield covers you until you fire" }, { "Health", "Returns by itself when nobody has hit you for a while" }, { "After it", "Everything is built up again for the next battle" } } },
	{ "CAREER", { { "Daily rewards", "Seven days in a row, the last one is the biggest" }, { "Missions", "Three every day, three harder ones every week. They pay by themselves" }, { "Mastery", "Every weapon has ten levels: use it to reach them" }, { "Achievements", "Pay credits, and some bring a charm or a kill effect" }, { "Leaderboards", "The best of all servers, also on the wall of the hall" } } },
	{ "KILLSTREAKS", { { "3 in a row", "Recon sweep: your team sees every enemy" }, { "5 in a row", "Airstrike: jets drop a line of bombs where you aim" }, { "8 in a row", "Gunship: a helicopter circles and shoots what it sees" }, { "12 in a row", "Artillery barrage on the area you mark" }, { "How", "Press K, aim at the ground, fire. The aim button cancels" }, { "Keep it", "A reward stays yours until you use it, even after you are hit" } } },
	{ "LEVELS AND ARMORY", { { "Experience", "Every point counts: eliminations, assists, objectives, wins" }, { "Levels", "Each one pays credits and unlocks equipment; some give a free vehicle" }, { "Bonus", "The higher your level, the more credits you earn, up to double" }, { "Armory", "Weapons, attachments, skins, uniforms, emotes, upgrades and paint" }, { "My loadout", "The first soldier on the deploy screen carries what you chose there" } } },
	{ "GAME MODES", { { "Team Deathmatch", "Every elimination is a point" }, { "Domination", "Hold the three sectors; each one pays by the second" }, { "King of the Hill", "One hill that moves. Stand on it alone" }, { "Spawn Siege", "Blow up their three generators, protect yours" }, { "Capture the Flag", "Bring their flag to your own" }, { "Free for All", "No teams: everybody is an enemy" }, { "Elimination", "Your side has forty lives. Last side standing wins" }, { "Rotation", "The rules change every ninety seconds. Three rounds win it" }, { "Voting", "After a battle: first the next mode, then its map" } } },
	{ "HAMMER", { { "Wheel or T", "Choose a piece: walls, ramps, bunker, mine, turrets" }, { "R", "Turn it" }, { "LMB", "Build. On a damaged friendly vehicle: repair. On an enemy: ouch" }, { "X", "Take your own piece away and get supplies back" }, { "Supplies", "Fill up by themselves. Engineers have twice as many" }, { "Supply crate", "Heals and hands out ammunition to your team" }, { "Sentry gun", "Shoots at soldiers and light vehicles by itself. Two turrets per player" }, { "Missile turret", "Shoots at aircraft. Hit it with the hammer to fill it up" } } },
	{ "DAMAGE", { { "Parts", "Hits break what they strike: wings, tail, engine, tracks, gun, turret, fuel, crew" }, { "R", "Put out a fire, or repair on the spot. A tank has to stand still for it" }, { "Crew hit", "Somebody else takes the seat after a few seconds" }, { "E or X", "Get out; X in the air is the parachute. You stay aboard until then, whatever is missing" } } },
	{ "CREDITS", { { "Tier I", "Free for everyone, right away" }, { "Tier II to V", "Unlock with credits, or with Robux if you are in a hurry" }, { "Earn", "Kills, sectors, flags, time in battle, and a bonus at the end" } } },
	{ "TEAMS", { { "One of each", "Your team can have one jet, one helicopter, one tank and one boat in the battle at a time" }, { "Destroyed?", "Then the place is free and anybody can take the next one" }, { "Bots", "Fill in while few people are playing, and make room for you" } } },
	{ "ALWAYS", { { "V", "Cockpit or external view" }, { "C (hold)", "Look around freely" }, { "E or X", "Get out. In flight only X: eject" }, { "J", "Take the controls from the passenger seat" }, { "M", "Tactical map" }, { "Tab", "Scoreboard" }, { "P", "Menu" } } },
}
local TOUCH = { { "Left stick", "Fly toward, drive or walk" }, { "Drag the right side", "Look and aim" }, { "Amber lever", "Throttle, or collective in helicopters" }, { "FIRE", "Guns" }, { "MELEE", "Knife" }, { "EMOTE", "Gestures" }, { "STRIKE", "Killstreak reward: tap, aim, FIRE" }, { "RUN", "Sprint" }, { "CROUCH", "Crouch; while running: slide" }, { "JUMP", "Jump" }, { "HAMMER", "Build" }, { "LAUNCH", "Missiles, rockets, bombs" }, { "HOLD", "Fix a laser point" }, { "WPN", "Next weapon" }, { "VIEW", "Cockpit or external view" } }
function M.manual()
	local body = window("Field manual", 720, 720)
	local groups = if compact then { { "TOUCH", TOUCH } } else MANUAL
	for _, g in groups do
		text({ Text = g[1], FontFace = Ui.HEAD, TextSize = 19, TextColor3 = AMBER, Size = UDim2.new(1, 0, 0, 34), ZIndex = 52, Parent = body })
		for _, l in g[2] do
			local r = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 25), ZIndex = 52, Parent = body })
			text({ Text = l[1], FontFace = Ui.MONO, TextSize = 14, Size = UDim2.new(0, 170, 1, 0), ZIndex = 52, Parent = r })
			text({ Text = l[2], TextSize = 16, TextColor3 = DIM, Position = UDim2.fromOffset(180, 0), Size = UDim2.new(1, -180, 1, 0), ZIndex = 52, Parent = r })
		end
	end
	text({ Text = "Taking off: full throttle, wait for the instructor to rotate near 300 km/h. Landing: gear and flaps below 450, touch down under 300, then hold B. Park on your own base to rearm and repair.", TextWrapped = true, TextSize = 16, Size = UDim2.new(1, -14, 0, 74), ZIndex = 52, Parent = body })
end

function M.host()
	local body = window("Host console", 640, 620)
	local modeI, mapI = 1, 1
	local ids = Modes[Modes.ORDER[1]].maps -- only maps on which this mode can be played
	local again = nil :: any
	stepper(body, "Mode", nil, function()
		return Modes[Modes.ORDER[modeI]].name
	end, function(d)
		modeI = (modeI + d - 1) % #Modes.ORDER + 1
		ids, mapI = Modes[Modes.ORDER[modeI]].maps, 1
		again()
	end)
	again = stepper(body, "Theatre", nil, function()
		return Maps[ids[mapI]].name
	end, function(d)
		mapI = (mapI + d - 1) % #ids + 1
	end)
	button({ Text = "LOAD THIS BATTLE", TextColor3 = INK, BackgroundColor3 = AMBER, Size = UDim2.new(1, -14, 0, 42), ZIndex = 53, Parent = body }, function()
		Net.Action:FireServer("Admin", "Match", Modes.ORDER[modeI], ids[mapI])
		closeModal()
	end)
	local kinds = { "clear", "rain", "storm", "fog", "snow", "blizzard", "dust", "sandstorm" }
	local w = math.max(table.find(kinds, match:GetAttribute("Weather") or "clear") or 1, 1)
	stepper(body, "Weather", nil, function()
		return kinds[w]
	end, function(d)
		w = (w + d - 1) % #kinds + 1
		Net.Action:FireServer("Admin", "Weather", kinds[w])
	end)
	local h = 12
	stepper(body, "Time of day", nil, function()
		return string.format("%02d:00", h)
	end, function(d)
		h = (h + d) % 24
		Net.Action:FireServer("Admin", "Clock", h)
	end)
	local bots = match:GetAttribute("Bots") or 6
	stepper(body, "Bots per side", nil, function()
		return tostring(bots)
	end, function(d)
		bots = math.clamp(bots + d, 0, 12)
		Net.Action:FireServer("Admin", "Bots", bots)
	end)
	button({ Text = "ROBUX SHOP: SET UP", BackgroundColor3 = LINE, Size = UDim2.new(1, -14, 0, 38), ZIndex = 53, Parent = body }, function()
		M.shopSetup()
	end)
	button({ Text = "END ROUND AND VOTE", BackgroundColor3 = LINE, Size = UDim2.new(1, -14, 0, 38), ZIndex = 53, Parent = body }, function()
		Net.Action:FireServer("Admin", "EndRound")
		closeModal()
	end)
end

function M.pause()
	local body = window("Paused", 400, if me:GetAttribute("Admin") then 550 else 500)
	local function item(label, fn)
		button({ Text = label, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 19, BackgroundColor3 = LINE, BackgroundTransparency = 0.6, Size = UDim2.new(1, -14, 0, 46), ZIndex = 53, Parent = body }, fn):FindFirstChildOfClass("UIPadding")
	end
	item("   Resume", closeModal)
	if not me:GetAttribute("Alive") then
		item("   Armory", M.armory)
	end
	item("   Settings", M.settings)
	item("   Field manual", M.manual)
	if me:GetAttribute("Admin") then
		item("   Host console", M.host)
	end
	if me:GetAttribute("Alive") then
		local block = Maps[match:GetAttribute("Map") or ""]
		item(if block and block.voxel then "   Change weapons and start again" else "   Abandon and redeploy", function()
			closeModal()
			Fallen.choosing = true
			Net.Action:FireServer("Redeploy")
		end)
	end
	item("   Leave to the lobby", function()
		closeModal()
		Net.Action:FireServer("Quit")
	end)
end

-- For the owner: which products Roblox has to have before the green buttons work, and which of
-- them the game has found.
function M.shopSetup()
	local body = window("Robux shop: set up", 700, 760)
	local function line(s, h, color)
		return text({ Text = s, TextWrapped = true, TextSize = 16, TextColor3 = color or BONE, Size = UDim2.new(1, -14, 0, h), ZIndex = 52, Parent = body })
	end
	line("Only the owner of the game can do this, once, on the Roblox website:", 24, AMBER)
	line("1.  Publish the game (Studio: File > Publish to Roblox).", 22)
	line("2.  Open create.roblox.com, click your game, then Monetization > Developer Products.", 22)
	line("3.  Create a product for every line below. Copy the name exactly; the price is a suggestion.", 22)
	line("4.  Come back and press LOOK AGAIN. The game finds the products by their names.", 22)
	for _, item in Shop.ITEMS do
		local robux, on = Wallet.robux(item.key, item.robux)
		local r = row(body, item.name, if on then "Found. Players can buy it." else "Not found yet")
		text({ Text = (if on then "ON SALE   " else "") .. Wallet.ROBUX .. " " .. robux, FontFace = Ui.BOLD, TextSize = 17, TextColor3 = if on then Ui.GREEN else DIM, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(200, 30), ZIndex = 53, Parent = r })
	end
	button({ Text = "LOOK AGAIN", TextColor3 = INK, BackgroundColor3 = AMBER, Size = UDim2.new(1, -14, 0, 42), ZIndex = 53, Parent = body }, function()
		Net.Action:FireServer("Admin", "Shop")
		closeModal()
	end)
end

function M.armory(tab: any)
	closeModal()
	Armory.open(if type(tab) == "string" then tab else nil) -- as a click it brings the button
end

-- shop ---------------------------------------------------------------------------------------
function M.shop()
	local body = window("Shop", 680, 680)
	local head = text({ Text = "", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = AMBER, Size = UDim2.new(1, 0, 0, 34), ZIndex = 52, Parent = body })
	head.Text = Wallet.comma(Wallet.credits) .. " credits" .. (if Wallet.vip then "   VIP: double credits" else "")
	text({ Text = "Everything can be unlocked just by playing. Robux only gets you there faster, and the style pack is looks only.", TextWrapped = true, TextSize = 16, TextColor3 = DIM, Size = UDim2.new(1, -14, 0, 44), ZIndex = 52, Parent = body })
	local admin = me:GetAttribute("Admin")
	if Wallet.free then
		text({ Text = "Every vehicle and soldier is yours for free.", FontFace = Ui.BOLD, TextSize = 18, TextColor3 = Ui.GREEN, Size = UDim2.new(1, 0, 0, 28), ZIndex = 52, Parent = body })
	end
	local function item(label, note, key, robux, owned, fire)
		local r = row(body, label, note)
		local cost, on = Wallet.robux(key, robux)
		local b = button({ Text = if owned then "OWNED" elseif on then Wallet.ROBUX .. " " .. cost elseif admin then "SET UP" else "COMING SOON", TextSize = 16, TextColor3 = if owned or not on then DIM else INK, BackgroundColor3 = if owned or not on then LINE else Ui.GREEN, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(132, 36), ZIndex = 53, Parent = r }, function()
			if owned then
				return
			elseif on then
				fire()
			elseif admin then
				M.shopSetup()
			end
		end)
		return b
	end
	text({ Text = "CREDITS", FontFace = Ui.HEAD, TextSize = 19, TextColor3 = AMBER, Size = UDim2.new(1, 0, 0, 34), ZIndex = 52, Parent = body })
	for i, p in Shop.PACKS do
		item(p.name, Wallet.comma(p.credits) .. " credits", "pack" .. i, p.robux, false, function()
			Net.Action:FireServer("Order", "pack", i)
		end)
	end
	text({ Text = "PASSES (BUY ONCE, KEEP FOR EVER)", FontFace = Ui.HEAD, TextSize = 19, TextColor3 = AMBER, Size = UDim2.new(1, 0, 0, 34), ZIndex = 52, Parent = body })
	for _, p in Shop.PASSES do
		item(p.name, p.text, p.id, p.robux, Wallet[p.id] == true, function()
			Net.Action:FireServer("Order", "pass", p.id)
		end)
	end
	button({ Text = "WEAPONS, SKINS AND UPGRADES FOR CREDITS: TO THE ARMORY", TextSize = 16, TextColor3 = INK, BackgroundColor3 = AMBER, Size = UDim2.new(1, -14, 0, 40), ZIndex = 53, Parent = body }, M.armory)
	text({ Text = "Single vehicles: pick a locked one in the hangar and press the green button.", TextSize = 15, TextColor3 = DIM, Size = UDim2.new(1, -14, 0, 34), ZIndex = 52, Parent = body })
	if Wallet.temp then
		text({ Text = "Test session: progress is not being saved.", TextSize = 15, TextColor3 = RED, Size = UDim2.new(1, -14, 0, 26), ZIndex = 52, Parent = body })
	end
end

-- short messages while no HUD is on screen
local _, noticeStage = Ui.screen("Notice", 20)
local noticeUntil = 0
local noticeLabel = make("TextLabel", { Text = "", FontFace = Ui.BOLD, TextSize = if compact then 17 else 21, TextColor3 = INK, BackgroundColor3 = AMBER, AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 196 else 250), Size = UDim2.fromOffset(0, if compact then 36 else 44), Visible = false, Parent = noticeStage }, { Ui.pad(18, 0) })
function M.notice(s: string)
	noticeLabel.Text = s
	noticeUntil = os.clock() + 4.5
end
Armory.notice, Career.notice = M.notice, M.notice
function M.unlocked(id: string)
	Hud.toast(Defs[id].name .. " unlocked")
	M.notice(Defs[id].name .. " unlocked!")
	Audio.ui("radio_static", 0.6, 1.4)
end

-- deploy ------------------------------------------------------------------------------------
local CLASS = { { "infantry", "SOLDIERS" }, { "jet", "JETS" }, { "heli", "HELICOPTERS" }, { "tank", "TANKS" }, { "ifv", "IFV" }, { "apc", "APC" }, { "car", "JEEPS" }, { "boat", "BOATS" } }
local ORDER = { infantry = { "Custom", table.unpack(Defs.KITS) } } :: { [string]: { string } }
for _, id in Defs.ORDER do
	local c = Defs[id].class
	ORDER[c] = ORDER[c] or {}
	table.insert(ORDER[c], id)
end
local nation = nil :: string? -- hangar filter
local pick = { class = "infantry", id = "Custom", point = "HOME" }
local function first(class): string
	return Wallet.best(class)
end
local deploy = make("Frame", { Name = "Deploy", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = stage })
do -- scrims keep type legible over any weather
	local function scrim(props, rot, from)
		props.BackgroundColor3 = INK
		props.Parent = deploy
		make("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(from, 1), Parent = make("Frame", props) })
	end
	scrim({ Size = UDim2.new(0, if compact then 520 else 860, 1, 0), ZIndex = 0 }, 0, 0.08)
	scrim({ Size = UDim2.new(1, 0, 0, if compact then 70 else 130), ZIndex = 0 }, 90, 0.4)
	scrim({ Size = UDim2.new(1, 0, 0, if compact then 170 else 300), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), ZIndex = 0 }, -90, 0.15)
end
local topY = if compact then 14 else 40
text({ Text = Config.TITLE, FontFace = Ui.HEAD, TextSize = if compact then 28 else 46, Position = UDim2.fromOffset(PX, topY), Size = UDim2.fromOffset(500, if compact then 32 else 50), Parent = deploy })
local where = text({ Text = "", TextSize = if compact then 14 else 18, TextColor3 = DIM, Position = UDim2.fromOffset(PX, topY + (if compact then 32 else 54)), Size = UDim2.fromOffset(560, 22), Parent = deploy })
local tabsY = topY + (if compact then 62 else 98)
local tabs = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(PX, tabsY), Size = UDim2.fromOffset(700, 34), Parent = deploy }, { Ui.list("Horizontal", if compact then 14 else 20) })
local listH = if compact then 330 else 610
local flags = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(PX, tabsY + 40), Size = UDim2.fromOffset(500, 28), Parent = deploy }, { Ui.list("Horizontal", 4) })
local list = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(PX, tabsY + (if compact then 70 else 84)), Size = UDim2.fromOffset(if compact then 236 else 350, listH), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = LINE, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = deploy }, { Ui.list("Vertical", 3) })

-- card: name, character, stats, armament
local card = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, if compact then 290 else 440, 1, if compact then -18 else -44), Size = UDim2.fromOffset(if compact then 440 else 680, if compact then 170 else 230), Parent = deploy })
local cName = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 44 else 78, Size = UDim2.new(1, 0, 0, if compact then 48 else 84), Parent = card })
local cRole = text({ Text = "", TextSize = if compact then 15 else 19, TextColor3 = AMBER, Position = UDim2.fromOffset(2, if compact then 48 else 86), Size = UDim2.new(1, 0, 0, 22), Parent = card })
local cStats = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, if compact then 78 else 122), Size = UDim2.fromOffset(if compact then 180 else 270, 100), Parent = card }, { Ui.list("Vertical", if compact then 3 else 7) })
local cArms = text({ Text = "", TextSize = if compact then 13 else 16, TextColor3 = BONE, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.25, Position = UDim2.fromOffset(if compact then 210 else 320, if compact then 76 else 120), Size = UDim2.fromOffset(if compact then 230 else 350, 110), Parent = card })

-- right column
local mapSize = if compact then 214 else 330
local side = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -PX, 1, if compact then -18 else -44), Size = UDim2.fromOffset(mapSize, mapSize + (if compact then 100 else 136)), Parent = deploy }, {})
local map = TacMap.widget(side, mapSize, {}, function(id)
	M.choosePoint(id)
end)
local pointLine = text({ Text = "", TextSize = if compact then 14 else 17, Position = UDim2.fromOffset(0, mapSize + 8), Size = UDim2.new(1, 0, 0, 22), Parent = side })
local go = button({ Text = "DEPLOY", FontFace = Ui.HEAD, TextSize = if compact then 32 else 46, BackgroundColor3 = AMBER, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, if compact then 54 else 76), Parent = side }, function()
	M.requestDeploy()
end)
local pay = button({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 26 else 36, BackgroundColor3 = Ui.GREEN, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.34, 0, 0, if compact then 54 else 76), Visible = false, Parent = side }, function()
	local _, on = Wallet.robux("tier" .. Defs[pick.id].tier, 0)
	if on then
		Net.Action:FireServer("Order", "vehicle", pick.id)
	elseif me:GetAttribute("Admin") then
		M.shopSetup()
	else
		M.notice("Buying with Robux is coming soon. Unlock it with credits.")
	end
end)
local menuBar = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PX, 0, topY), Size = UDim2.fromOffset(700, 34), Parent = deploy }, { Ui.list("Horizontal", if compact then 16 else 26, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local sideButton
local function link(label, fn, order)
	return button({ Text = label, TextSize = if compact then 14 else 16, TextColor3 = BONE, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = order, Parent = menuBar }, fn)
end
local creditLink = link("", function()
	M.shop()
end, 0)
creditLink.TextColor3 = AMBER
sideButton = link("", function()
	Net.Action:FireServer("Lobby")
end, 1)
link("ARMORY", M.armory, 1).TextColor3 = AMBER
link("SCORES", function()
	M.scores(true)
end, 2)
link(if compact then "HELP" else "FIELD MANUAL", M.manual, 3)
link("SETTINGS", M.settings, 4)
local hostLink = link("HOST", M.host, 5)

local STATS = {
	jet = { { "Speed", "vmax", 860 }, { "Turn", "gmax", 9.5 }, { "Roll", "roll", 3.8 }, { "Climb", "wet", 31 }, { "Structure", "hp", 900 } },
	heli = { { "Speed", "vmax", 130 }, { "Lift", "lift", 2.2 }, { "Climb", "climb", 36 }, { "Yaw", "yaw", 1.8 }, { "Structure", "hp", 1000 } },
	boat = { { "Speed", "vmax", 100 }, { "Handling", "turn", 1.25 }, { "Turret", "turret", 2.6 }, { "Structure", "hp", 1300 } },
	ground = { { "Speed", "vmax", 100 }, { "Power", "power", 36 }, { "Turret", "turret", 1.4 }, { "Structure", "hp", 1300 } },
}
local rows = {}
local function describe()
	for _, c in cStats:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local d = Defs[pick.id]
	cArms.TextWrapped = d.class == "infantry"
	if d.class == "infantry" then
		cName.Text = d.name
		if d.custom then
			local l = Wallet.loadout or Gear.fresh()
			cRole.Text = d.role
			local t = {}
			for _, slot in Gear.SLOTS do
				local id = l[slot]
				local n = 0
				for _ in l.mods[id] or {} do
					n += 1
				end
				table.insert(t, WDefs[id].name .. (if n > 0 then '   <font color="#B8C6E8">' .. n .. (if n == 1 then " attachment" else " attachments") .. "</font>" else ""))
			end
			cArms.Text = table.concat(t, "\n") .. '\n<font color="#FFCA28">Change it in the ARMORY</font>'
			return
		end
		cRole.Text = Shop.NATION_NAME[d.nation] .. "   Tier " .. Shop.TIERS[d.tier].name .. "   " .. d.role
		local t = {}
		for _, id in d.arms do
			local w = WDefs[id]
			table.insert(t, w.name .. '   <font color="#B8C6E8">' .. w.mag .. " / " .. w.reserve .. "</font>")
		end
		table.insert(t, d.frags .. " grenades, " .. d.smokes .. " smoke")
		cArms.Text = table.concat(t, "\n") .. '\n<font color="#B8C6E8">' .. d.text .. "</font>"
		return
	end
	cName.Text = d.name
	cRole.Text = Shop.NATION_NAME[d.nation] .. "   Tier " .. Shop.TIERS[d.tier].name .. "   " .. (d.role or "Armour") .. (if d.seats and d.seats > 1 and not compact then "   crew " .. d.seats else "")
	for _, s in STATS[if d.air or d.boat then d.class else "ground"] do
		local v = d[s[2]]
		if type(v) == "number" then
			local r = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if compact then 14 else 15), Parent = cStats })
			text({ Text = s[1], TextSize = if compact then 13 else 15, TextColor3 = DIM, Size = UDim2.new(0, 74, 1, 0), Parent = r })
			local bar = make("Frame", { BackgroundColor3 = LINE, BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 80, 0.5, 0), Size = UDim2.new(1, -80, 0, 4), Parent = r })
			make("Frame", { BackgroundColor3 = BONE, Size = UDim2.fromScale(math.clamp(v / s[3], 0.03, 1), 1), Parent = bar })
		end
	end
	local t = {}
	for _, w in d.weapons or {} do
		table.insert(t, WDefs[w[1]].name .. '   <font color="#B8C6E8">' .. w[2] .. "</font>")
	end
	cArms.Text = if #t > 0 then table.concat(t, "\n") else "Unarmed. Fast, light, four seats for a rifle squad."
end

local function mode()
	return Modes.on(match:GetAttribute("Mode") or "Conquest", match:GetAttribute("Map"), match:GetAttribute("Leg")) or Modes.Conquest
end

local function fillList()
	for _, c in list:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	table.clear(rows)
	for i, id in ORDER[pick.class] do
		local d = Defs[id]
		if nation and d.nation ~= nation and not d.custom then
			continue
		end
		local mineToo = Wallet.owns(id)
		local b = button({ Text = "", BackgroundColor3 = PANEL, BackgroundTransparency = 0.55, LayoutOrder = i, Size = UDim2.new(1, -8, 0, if compact then 40 else 50), Parent = list }, function()
			M.choose(id)
		end)
		text({ Text = d.name, FontFace = Ui.HEAD, TextSize = if compact then 17 else 22, TextColor3 = if mineToo then BONE else DIM, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -20, 1, 0), Parent = b })
		local tag = if d.custom then "" else d.nation .. "  " .. Shop.TIERS[d.tier].name
		text({ Text = tag, TextSize = if compact then 12 else 14, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -12, 0.5, 4), Parent = b })
		text({ Text = if d.custom then "YOURS" elseif Shop.STARTER[id] or Wallet.free then "FREE" elseif mineToo then "UNLOCKED" else Wallet.comma(Shop.price(d)), FontFace = Ui.BOLD, TextSize = if compact then 12 else 14, TextColor3 = if mineToo then Ui.GREEN else AMBER, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 0, 0.5, -2), Size = UDim2.new(1, -12, 0.5, 0), Parent = b })
		local mark = make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.new(0, 4, 1, 0), Parent = b })
		rows[id] = { b = b, mark = mark }
	end
end

local tabButtons, flagButtons = {}, {}
local TAB = {}
for _, c in CLASS do
	TAB[c[1]] = c[2]
end
local SLOT = { jet = "jet", heli = "helicopter", tank = "tank", boat = "boat" }
-- who has my side's only jet, tank, helicopter or boat: "" nobody, "bot" a bot that makes room
function M.taken(class: string): string
	return match:GetAttribute("Slot_" .. (me:GetAttribute("Side") or "Volk") .. "_" .. class) or ""
end
local refresh
local function water(): boolean -- does this map have harbours?
	local m = Maps[match:GetAttribute("Map") or ""]
	return type(m) == "table" and (m.river or m.coast) ~= nil
end
function refresh()
	local allowed = mode().classes
	if not table.find(allowed, pick.class) or (pick.class == "boat" and not water()) then
		pick.class = allowed[1]
		pick.id = first(pick.class)
	end
	for i, n in { "ALL", table.unpack(Shop.NATIONS) } do
		local key = if n ~= "ALL" then n else nil
		local b = flagButtons[n]
		if not b then
			b = button({ Text = n, TextSize = if compact then 12 else 14, LayoutOrder = i, Size = UDim2.fromOffset(if compact then 36 else 52, if compact then 24 else 28), Parent = flags }, function()
				nation = key
				refresh()
			end)
			flagButtons[n] = b
		end
		b.BackgroundColor3 = if nation == key then AMBER else PANEL
		b.TextColor3 = if nation == key then INK else BONE
	end
	for i, c in CLASS do
		local b = tabButtons[c[1]]
		if not b then
			b = button({ Text = c[2], TextSize = if compact then 14 else 17, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = i, Parent = tabs }, function()
				pick.class = c[1]
				M.choose(first(c[1]))
			end)
			b:SetAttribute("Rule", true)
			make("Frame", { Name = "Rule", BackgroundColor3 = AMBER, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), Parent = b })
			tabButtons[c[1]] = b
		end
		b.Visible = table.find(allowed, c[1]) ~= nil and (c[1] ~= "boat" or water())
		b.TextColor3 = if c[1] == pick.class then BONE else DIM
		b.Rule.Visible = c[1] == pick.class
	end
	fillList()
	for id, r in rows do
		r.mark.Visible = id == pick.id
		r.b.BackgroundTransparency = if id == pick.id then 0.1 else 0.55
	end
	describe()
	Showroom.show(pick.id)
end

function M.choose(id: string)
	pick.id = id
	if pick.point == "HOME" and Defs[id].class ~= M.lastClass and mode().forward then
		pick.point = "FRONT" -- soldiers start near the fighting where the rules allow it; update() checks
	end
	M.lastClass = Defs[id].class
	refresh()
end
local function frontOk(): boolean
	return mode().forward == true and (pick.class == "infantry" or pick.class == "car" or pick.class == "apc")
end
local function zoneOpen(id): boolean
	if id == "FRONT" then
		return frontOk()
	end
	local z = match:FindFirstChild(id)
	return (pick.class == "infantry" or pick.class == "car" or pick.class == "apc") and z ~= nil and z:GetAttribute("Owner") == me:GetAttribute("Side")
end
function M.choosePoint(id: string)
	if id == pick.point then
		pick.point = "HOME"
	elseif id == "HOME" or id == "AIR" or zoneOpen(id) then
		pick.point = id
	else
		Hud.toast("Only infantry, APCs and light vehicles deploy at a sector you hold.")
	end
end
local askedAt, buyAt = 0, -10
function M.requestDeploy()
	if not Wallet.owns(pick.id) then
		local d = Defs[pick.id]
		if Wallet.token(d) or Wallet.credits >= Shop.price(d) then
			if os.clock() - buyAt < 3 then -- second tap confirms
				buyAt = -10
				Net.Action:FireServer("Buy", pick.id)
			else
				buyAt = os.clock()
			end
		else
			M.shop()
		end
		return
	end
	local wait = (me:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
	if wait > 0 or os.clock() - askedAt < 1.2 then
		return
	end
	askedAt = os.clock()
	Net.Action:FireServer("Spawn", pick.id, if pick.point ~= "HOME" and pick.point ~= "AIR" then pick.point else nil, pick.point == "AIR")
end

-- full tactical map ----------------------------------------------------------------------------
local bigFrame = make("Frame", { Name = "Map", BackgroundColor3 = INK, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20, Parent = stage })
local bigSize = if compact then 470 else 800
local big = TacMap.widget(bigFrame, bigSize, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 21 })
Controls.on("Map", function(d)
	if d and me:GetAttribute("Alive") then
		bigFrame.Visible = not bigFrame.Visible
	end
end)

-- scoreboard --------------------------------------------------------------------------------------
local board = make("Frame", { Name = "Scores", BackgroundColor3 = INK, BackgroundTransparency = 0.12, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if compact then 860 else 1100, if compact then 460 else 640), Visible = false, ZIndex = 30, Parent = stage })
local columns = {}
local COL = { { "DisplayName", 0, 0.4 }, { "Level", 0.4, 0.1 }, { "Score", 0.5, 0.15 }, { "Kills", 0.65, 0.12 }, { "Assists", 0.77, 0.12 }, { "Deaths", 0.89, 0.11 } }
for i, s in { "Volk", "Sokol" } do
	local c = make("Frame", { Name = s, BackgroundTransparency = 1, Position = UDim2.new((i - 1) * 0.5, 28, 0, 24), Size = UDim2.new(0.5, -56, 1, -48), ZIndex = 31, Parent = board }, { Ui.list("Vertical", 2) })
	local h = text({ Text = Config.TEAMS[s].name, FontFace = Ui.HEAD, TextSize = 28, TextColor3 = Config.TEAMS[s].color, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = -2, ZIndex = 31, Parent = c })
	columns[s] = { frame = c, rows = {}, head = h }
end
local function line(c, i: number)
	local r = c.rows[i]
	if not r then
		r = { frame = make("Frame", { BackgroundColor3 = PANEL, BackgroundTransparency = if i % 2 == 0 then 0.4 else 0.75, Size = UDim2.new(1, 0, 0, if compact then 22 else 30), LayoutOrder = i, ZIndex = 31, Parent = c.frame }), cells = {} }
		for k, col in COL do
			r.cells[k] = text({ Text = "", TextSize = 16, FontFace = if k == 1 then Ui.BODY else Ui.MONO, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = if k == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, Position = UDim2.new(col[2], if k == 1 then 8 else 0, 0, 0), Size = UDim2.new(col[3], -8, 1, 0), ZIndex = 32, Parent = r.frame })
		end
		c.rows[i] = r
	end
	r.frame.Visible = true
	return r
end
-- everybody on the field, bots included. In Free for All there is one list, cut in two halves.
local function fillScores()
	local solo = mode().solo
	local all = Victory.ranks()
	local at = 0
	for i, s in { "Volk", "Sokol" } do
		local c = columns[s]
		local list_ = {}
		for n, e in all do
			if (solo and (n > 9) == (i == 2)) or e.side == s then
				table.insert(list_, e)
			end
		end
		c.head.Text = if not solo then Config.TEAMS[s].name elseif i == 1 then "FREE FOR ALL" else ""
		c.head.TextColor3 = if solo then AMBER else Config.TEAMS[s].color
		local h = line(c, 1)
		for k, n in { "Name", "LV", "Score", "Kills", "Help", "Lost" } do
			h.cells[k].Text, h.cells[k].TextColor3 = n, DIM
		end
		for j, e in list_ do
			local r = line(c, j + 1)
			local p = e.player
			at += 1
			r.cells[1].Text = (if solo then at .. "  " else "") .. e.name
			r.cells[2].Text = if p then tostring(p:GetAttribute("Level") or 1) else "BOT"
			r.cells[3].Text, r.cells[4].Text = tostring(e.score), tostring(e.kills)
			r.cells[5].Text = if p then tostring(p:GetAttribute("Assists") or 0) else "-"
			r.cells[6].Text = tostring(e.deaths)
			for _, cell in r.cells do
				cell.TextColor3 = if p == me then AMBER elseif p then BONE else DIM:Lerp(BONE, 0.45)
			end
		end
		for j = #list_ + 2, #c.rows do
			c.rows[j].frame.Visible = false
		end
	end
end
local pinned = false
function M.scores(on: boolean)
	board.Visible = on
	pinned = on and M.deploying
end
Controls.on("Scores", function(d)
	if not pinned or d then
		pinned = false
		board.Visible = d
	end
end)
button({ Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 33, Parent = board }, function()
	M.scores(false)
end)

-- results and vote -----------------------------------------------------------------------------------
local result = make("Frame", { Name = "Result", BackgroundColor3 = INK, BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 40, Parent = stage })
local rTitle = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 60 else 110, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, if compact then 0.06 else 0.12), Size = UDim2.new(1, 0, 0, if compact then 70 else 120), ZIndex = 41, Parent = result })
local rSub = text({ Text = "", TextSize = if compact then 17 else 22, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, if compact then 0.06 else 0.12, if compact then 74 else 124), Size = UDim2.new(1, 0, 0, 28), ZIndex = 41, Parent = result })
-- the three best of the winners, under the podium
local tops = {}
for i = 1, 3 do
	local x = ({ 0, -1, 1 })[i]
	local f = make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.2, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, x * (if compact then 250 else 360), 1, if compact then -24 else -70), Size = UDim2.fromOffset(if compact then 230 else 330, if compact then 62 else 92), ZIndex = 41, Parent = result }, { make("UICorner", { CornerRadius = UDim.new(0, 12) }) })
	tops[i] = {
		f = f,
		name = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 24 else 36, TextColor3 = if i == 1 then AMBER else BONE, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(6, if compact then 6 else 10), Size = UDim2.new(1, -12, 0, if compact then 26 else 38), ZIndex = 42, Parent = f }),
		note = text({ Text = "", TextSize = if compact then 14 else 18, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 34 else 54), Size = UDim2.new(1, 0, 0, 22), ZIndex = 42, Parent = f }),
	}
end
local rScores = button({ Text = "SCOREBOARD", FontFace = Ui.HEAD, TextSize = if compact then 18 else 24, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PX, 0, if compact then 14 else 40), Size = UDim2.fromOffset(if compact then 150 else 210, if compact then 36 else 48), ZIndex = 44, Parent = result }, function()
	M.scores(not board.Visible)
end)

-- what this battle was for me: figures on the left, and what it has brought
local sum = make("Frame", { Name = "Summary", BackgroundColor3 = INK, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(PX, if compact then 96 else 210), Size = UDim2.fromOffset(if compact then 236 else 340, if compact then 262 else 400), Visible = false, ZIndex = 41, Parent = result }, { make("UICorner", { CornerRadius = UDim.new(0, 12) }) })
local sRank = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 26 else 38, TextColor3 = AMBER, Position = UDim2.fromOffset(16, if compact then 8 else 14), Size = UDim2.new(1, -32, 0, if compact then 28 else 40), ZIndex = 42, Parent = sum })
local sCells = {}
for i, n in { "Score", "Eliminations", "Assists", "Deaths", "Headshots", "Best run" } do
	local h = if compact then 19 else 30
	local y = (if compact then 40 else 62) + (i - 1) * h
	text({ Text = n, TextSize = if compact then 15 else 20, TextColor3 = DIM, Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, h), ZIndex = 42, Parent = sum })
	sCells[i] = text({ Text = "0", FontFace = Ui.BOLD, TextSize = if compact then 16 else 22, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, h), ZIndex = 42, Parent = sum })
end
local sPay = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 20 else 28, TextColor3 = AMBER, Position = UDim2.new(0, 16, 1, if compact then -98 else -150), Size = UDim2.new(1, -32, 0, if compact then 24 else 34), ZIndex = 42, Parent = sum })
local sXp = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 20 else 28, Position = UDim2.new(0, 16, 1, if compact then -74 else -112), Size = UDim2.new(1, -32, 0, if compact then 24 else 34), ZIndex = 42, Parent = sum })
local sLevel = text({ Text = "", TextSize = if compact then 14 else 18, TextColor3 = DIM, Position = UDim2.new(0, 16, 1, if compact then -46 else -70), Size = UDim2.new(1, -32, 0, 22), ZIndex = 42, Parent = sum })
local sBar = make("Frame", { BackgroundColor3 = LINE, Position = UDim2.new(0, 16, 1, if compact then -20 else -36), Size = UDim2.new(1, -32, 0, if compact then 9 else 14), ZIndex = 42, Parent = sum }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local sFill = make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.fromScale(0, 1), ZIndex = 43, Parent = sBar }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local gain, gainAt = nil :: any, 0
-- from the server, when a battle is paid: { won, credits, xp, from = experience before it }
function M.summary(s)
	gain, gainAt = s, os.clock()
end
local function drawSummary()
	local place, of = 0, 0
	for i, e in Victory.ranks() do
		of += 1
		if e.player == me then
			place = i
		end
	end
	sRank.Text = if place > 0 then "PLACE " .. place .. " OF " .. of else "YOUR BATTLE"
	for i, n in { "Score", "Kills", "Assists", "Deaths", "Heads", "BestRun" } do
		sCells[i].Text = tostring(me:GetAttribute(n) or 0)
	end
	-- the numbers run up in front of his eyes
	local k = if gain then math.clamp((os.clock() - gainAt - 0.8) / 2.6, 0, 1) else 0
	k = 1 - (1 - k) ^ 3
	sPay.Text = "+" .. Wallet.comma(math.floor((if gain then gain.credits else 0) * k)) .. " CREDITS"
	sXp.Text = "+" .. Wallet.comma(math.floor((if gain then gain.xp else 0) * k)) .. " XP"
	local lv, into, need = Progress.at((if gain then gain.from + gain.xp * k else Wallet.xp or 0) // 1)
	sLevel.Text = "LEVEL " .. lv .. "   " .. Progress.rank(lv)
	sFill.Size = UDim2.fromScale(if lv >= Progress.MAX then 1 else into / need, 1)
end

-- the vote: a row of modes and a row of maps, one vote in each
local cards = { Mode = {}, Map = {} }
local cw, ch, cg = if compact then 236 else 330, if compact then 122 else 206, if compact then 12 else 20
local voteY = if compact then 118 else 210
for n, what in { "Mode", "Map" } do
	local y = voteY + (n - 1) * (ch + (if compact then 40 else 64))
	local h = text({ Text = if what == "Mode" then "GAME MODE" else "MAP", FontFace = Ui.HEAD, TextSize = if compact then 24 else 34, TextColor3 = AMBER, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, -(cw * 2 + cg * 1.5), 0, y - 4), Size = UDim2.fromOffset(400, if compact then 26 else 38), ZIndex = 41, Parent = result })
	cards[what].head = h
	for i = 1, 4 do
		local b = button({ Name = "Vote" .. what .. i, Text = "", BackgroundColor3 = PANEL, Position = UDim2.new(0.5, (i - 3) * (cw + cg) + cg / 2, 0, y), Size = UDim2.fromOffset(cw, ch), ZIndex = 41, Parent = result }, function()
			Net.Action:FireServer("Vote", what, i)
		end)
		cards[what][i] = {
			b = b,
			name = text({ Text = "", FontFace = Ui.HEAD, TextSize = if compact then 23 else 34, Position = UDim2.fromOffset(16, if compact then 8 else 14), Size = UDim2.new(1, -24, 0, if compact then 26 else 38), ZIndex = 42, Parent = b }),
			desc = text({ Text = "", TextSize = if compact then 13 else 17, TextColor3 = DIM, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, if compact then 36 else 58), Size = UDim2.new(1, -28, 0, if compact then 48 else 84), ZIndex = 42, Parent = b }),
			votes = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 15 else 21, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, if compact then -5 else -10), Size = UDim2.new(1, -28, 0, if compact then 20 else 28), ZIndex = 42, Parent = b }),
			bar = make("Frame", { BackgroundColor3 = AMBER, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, 4), ZIndex = 42, Parent = b }),
		}
	end
end

-- loading ------------------------------------------------------------------------------------------------
local TIPS = {
	"Vehicles stand ready on your base. Walk up to one and press E. Press E again to get out and fight on foot.",
	"A jet turns tightest near its corner speed. Too fast wastes G, too slow wastes lift.",
	"Tanks are thinnest at the back. Take the longer road round.",
	"Flares beat infrared missiles. Radar missiles must be out-turned or outrun; low flying helps.",
	"Descending slowly straight down puts a helicopter in its own wash. Keep some forward speed.",
	"Park on your own base with the engine idle to rearm and repair.",
	"Three eliminations in a row earn a recon sweep, five an airstrike, eight a gunship. Press K to use them.",
	"Set up your own weapons, attachments and skins in the ARMORY.",
	"A sentry gun built with the hammer keeps shooting while you do something else.",
	"Every level pays credits, and the bonus on everything you earn grows with it.",
	"Block maps: hold the sprint key and press crouch to slide. Jump out of the slide to keep your pace.",
	"Every wall on a block map can be shot away. Make your own door.",
	"Your health comes back after five seconds without a hit. Break off, breathe, come back.",
	"Shotguns and grenade launchers are loaded one by one: fire whenever you like, even half full.",
	"Changing your weapon, throwing or striking breaks off a reload.",
	"A head shot does more than twice the damage of a body shot.",
	"Trees fall, walls break, and floors come down with whoever is standing on them.",
}
local load = make("Frame", { Name = "Loading", BackgroundColor3 = INK, Size = UDim2.fromScale(1, 1), ZIndex = 100, Parent = stage })
local lMap = text({ Text = Config.TITLE, FontFace = Ui.HEAD, TextSize = if compact then 64 else 120, Position = UDim2.new(0, PX, 0.5, if compact then -90 else -150), Size = UDim2.new(1, -PX, 0, if compact then 76 else 136), ZIndex = 101, Parent = load })
local lSub = text({ Text = "", TextSize = if compact then 18 else 24, TextColor3 = DIM, Position = UDim2.new(0, PX + 4, 0.5, if compact then -8 else -8), Size = UDim2.new(1, -PX, 0, 30), ZIndex = 101, Parent = load })
local lBar = make("Frame", { BackgroundColor3 = LINE, Position = UDim2.new(0, PX + 4, 0.5, 48), Size = UDim2.new(0, if compact then 420 else 620, 0, 3), ZIndex = 101, Parent = load })
local lFill = make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.fromScale(0, 1), ZIndex = 102, Parent = lBar })
local lTip = text({ Text = TIPS[math.random(#TIPS)], TextSize = if compact then 15 else 19, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, PX + 4, 0.5, 70), Size = UDim2.new(0, if compact then 420 else 620, 0, 60), ZIndex = 101, Parent = load })
local loadShown, readyAt, tipAt, progress = true, nil, 0, 0

local shown, suggested = nil, false
local acc = 0
-- mode: "menu" when nothing is being controlled
function M.update(dt: number, state: string)
	local phase = match:GetAttribute("Phase")
	local now = os.clock()
	-- loading screen stays until the first machine is on the apron
	local building = phase == "Boot" or phase == "Loading" or phase == nil
	if building then
		readyAt = nil
	elseif not readyAt then
		readyAt = now
	end
	local wait = state ~= "lobby" and building or (state == "menu" and not Showroom.ready() and now - (readyAt or now) < 12 and loadShown)
	Factory.boost = wait
	if wait then
		loadShown = true
		load.Visible = true
		load.BackgroundTransparency = 0
		local m = Maps[match:GetAttribute("Map") or ""]
		lMap.Text = if m then m.name else Config.TITLE
		lSub.Text = if m then m.sub .. "   " .. mode().name else "Preparing"
		local want = if building then (match:GetAttribute("Progress") or 0) * 0.85 else 0.97
		progress += (want - progress) * math.min(1, dt * 4)
		lFill.Size = UDim2.fromScale(progress, 1)
		if now - tipAt > 6 then
			tipAt = now
			lTip.Text = TIPS[math.random(#TIPS)]
		end
	elseif loadShown then
		loadShown = false
		load.Visible = false
		progress = 0
	end
	-- deploy screen
	local deployOn = state == "menu" and phase == "Live" and not wait
	deployOn = deployOn and not Armory.isOpen()
	M.deploying = state == "menu"
	deploy.Visible = deployOn
	if state == "menu" and (phase == "Live") then
		local sig = tostring(me:GetAttribute("Side")) .. tostring(match:GetAttribute("Mode")) .. tostring(match:GetAttribute("Map")) .. Wallet.version
		if shown ~= sig then
			shown = sig
			if Wallet.ready and not suggested then -- open on the best machine they own
				suggested = true
				pick.id = first(pick.class)
			end
			pick.point = if frontOk() then "FRONT" else "HOME"
			refresh()
		else
			Showroom.show(pick.id)
		end
		if deployOn then
			local m = Maps[match:GetAttribute("Map")]
			local md = mode()
			where.Text = md.name .. "   " .. m.name .. (if md.free then "" else "   " .. clock(left("EndsAt")))
			local s = me:GetAttribute("Side") or "Volk"
			sideButton.Text = Config.TEAMS[s].name .. " TEAM: LEAVE"
			creditLink.Text = Wallet.comma(Wallet.credits) .. " CREDITS   SHOP"
			sideButton.TextColor3 = Config.TEAMS[s].color:Lerp(BONE, 0.4)
			hostLink.Visible = me:GetAttribute("Admin") == true
			if pick.point ~= "HOME" and pick.point ~= "AIR" and not zoneOpen(pick.point) then
				pick.point = "HOME"
			end
			local airOk = md.free and pick.class == "jet"
			if pick.point == "AIR" and not airOk then
				pick.point = "HOME"
			end
			local z = match:FindFirstChild(pick.point)
			pointLine.Text = if md.arena then (if md.solo then "Every man for himself. You start where it is quiet" else "You start with your team") elseif pick.point == "FRONT" then "You start near the front. Tap for the base" elseif frontOk() and pick.point == "HOME" then "You start on your base. Tap for the front" elseif md.airStart then "Airborne start at 3,500 m" elseif pick.point == "AIR" then "Airborne start. Tap to start on the runway" elseif airOk then "Runway start. Tap to start in the air" elseif z then "Deploying at " .. (z:GetAttribute("Title") or pick.point) elseif pick.class == "infantry" then "You start on your base, next to the vehicles" else "It stands ready on your base. You start beside it"
			local t = (me:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
			go.Text = if t > 0 then string.format("%d", math.ceil(t)) else "DEPLOY"
			go.BackgroundColor3 = if t > 0 then LINE else AMBER
			go.TextColor3 = if t > 0 then DIM else BONE
			local taken = M.taken(pick.class)
			if t <= 0 and taken ~= "" and taken ~= "bot" then -- one per team, and somebody has it
				go.Text, go.BackgroundColor3, go.TextColor3 = "IN USE", LINE, BONE
				pointLine.Text = "Your team's " .. SLOT[pick.class] .. ": " .. taken
			end
			for class, b in tabButtons do
				local limit = Config.LIMIT[class]
				if limit then
					local used = if M.taken(class) ~= "" and M.taken(class) ~= "bot" then 1 else 0
					b.Text = TAB[class] .. "  " .. (limit - used) .. "/" .. limit
				end
			end
			local locked = not Wallet.owns(pick.id)
			local robux = locked and pick.class ~= "infantry" -- soldiers are credits only
			pay.Visible = robux
			go.Size = UDim2.new(if robux then 0.64 else 1, 0, 0, if compact then 54 else 76)
			go.TextSize = if locked then (if compact then 17 else 23) else if compact then 26 else 34
			if locked then
				local d = Defs[pick.id]
				local price, tier = Shop.price(d), Shop.TIERS[d.tier]
				local free = Wallet.token(d)
				local can = free or Wallet.credits >= price
				go.Text = if can and os.clock() - buyAt < 3 then "TAP AGAIN" elseif free then "USE FREE UNLOCK" elseif can then "UNLOCK " .. Wallet.comma(price) else "NEED " .. Wallet.comma(price - Wallet.credits) .. " MORE"
				go.BackgroundColor3, go.TextColor3 = if can then AMBER else LINE, BONE
				local cost, on = Wallet.robux("tier" .. d.tier, tier.robux)
				pay.Text = if on then Wallet.ROBUX .. " " .. cost else "SOON"
				pay.BackgroundColor3, pay.TextColor3 = if on then Ui.GREEN else LINE, if on then BONE else DIM
			end
			map.draw(m.bases, if pick.point == "FRONT" then nil else pick.point, nil)
			if Controls.device == "gamepad" and not GuiService.SelectedObject then
				GuiService.SelectedObject = go
			end
		end
	elseif GuiService.SelectedObject and state ~= "lobby" and not Armory.isOpen() and phase ~= "Vote" then
		GuiService.SelectedObject = nil
	end
	if bigFrame.Visible then
		if state == "menu" then
			bigFrame.Visible = false
		else
			local m = Maps[match:GetAttribute("Map")]
			big.draw(m and m.bases, nil, nil)
		end
	end
	acc += dt
	if board.Visible and acc > 0.25 then
		acc = 0
		fillScores()
	end
	-- end of round
	local ending = (phase == "End" or phase == "Vote") and state ~= "lobby"
	noticeLabel.Visible = state ~= "vehicle" and state ~= "foot" and now < noticeUntil
	result.Visible = ending
	if ending then
		if not M.wasEnding then
			closeModal()
			Armory.close()
			board.Visible = false
		end
		local w = match:GetAttribute("Winner")
		local mine = me:GetAttribute("Side")
		local vote = phase == "Vote"
		if vote and not M.voting then
			board.Visible = false
			if Controls.device == "gamepad" then
				GuiService.SelectedObject = cards.Mode[1].b
			end
		end
		M.voting = vote
		result.BackgroundTransparency = if vote then 0.25 else 1
		if not vote and not Victory.on() then
			Victory.start()
		end
		rTitle.Text = if vote then "NEXT BATTLE" elseif w == "Draw" or not w then "DRAW" elseif w == mine then "VICTORY" else "DEFEAT"
		rTitle.TextColor3 = if vote or w == "Draw" or not w then BONE elseif w == mine then AMBER else RED
		local size = if vote then (if compact then 44 else 80) else if compact then 60 else 110
		rTitle.TextSize = size * 0.64
		rTitle.Position = UDim2.new(0.5, 0, 0, if vote then (if compact then 2 else 16) else if compact then 14 else 36)
		rSub.Position = UDim2.new(0.5, 0, 0, if vote then (if compact then 60 else 118) else if compact then 82 else 158)
		rSub.TextColor3 = BONE
		local md = mode()
		local second = match:GetAttribute("MapOption1") ~= nil
		if vote and second and not M.votingMap and Controls.device == "gamepad" then
			GuiService.SelectedObject = cards.Map[1].b
		end
		M.votingMap = vote and second
		local red, blue = match:GetAttribute(if md.legs then "WinsVolk" else "ScoreVolk") or 0, match:GetAttribute(if md.legs then "WinsSokol" else "ScoreSokol") or 0
		rSub.Text = if vote then (if second then "And now the map.  " else "Vote for the next game mode.  ") .. clock(left("EndsAt")) elseif md.solo then md.name .. "     " .. (match:GetAttribute("WinnerName") or "Nobody") .. " wins" else md.name .. "     RED " .. red .. "   BLUE " .. blue
		board.ZIndex = 45
		rScores.Visible = not vote
		sum.Visible = not vote and not board.Visible and mine ~= nil
		if sum.Visible then
			drawSummary()
		end
		local list_ = if vote then {} else Victory.best(if w and w ~= "Draw" then w else mine or "Volk")
		for i, t in tops do
			local p = list_[i]
			t.f.Visible = p ~= nil and not board.Visible
			if p then
				t.name.Text = p.name
				t.note.Text = p.score .. " points   " .. p.kills .. " eliminations"
			end
		end
		for what, set in cards do
			set.head.Visible = vote and match:GetAttribute(what .. "Option1") ~= nil
			local all = 0
			for i = 1, 4 do
				all += match:GetAttribute(what .. "Votes" .. i) or 0
			end
			for i = 1, 4 do
				local c = set[i]
				local id = match:GetAttribute(what .. "Option" .. i)
				c.b.Visible = vote and id ~= nil
				if vote and id then
					local d = if what == "Mode" then Modes[id] else Maps[id]
					local n = match:GetAttribute(what .. "Votes" .. i) or 0
					local on = me:GetAttribute("Vote" .. what) == i
					local won = match:GetAttribute("Voted" .. what) == id
					c.name.Text, c.desc.Text = d.name, d.desc or d.sub
					c.votes.Text = if won then "CHOSEN" else n .. (if n == 1 then " VOTE" else " VOTES") .. (if on then "   YOURS" else "")
					c.votes.TextColor3 = if won or on then AMBER else BONE
					c.b.BackgroundColor3 = if won then Ui.GREEN:Lerp(INK, 0.45) elseif on then LINE else PANEL
					c.bar.Size = UDim2.new(if all > 0 then n / all else 0, 0, 0, 4)
				end
			end
		end
		M.wasEnding = true
	elseif M.wasEnding then
		M.wasEnding, M.voting = false, false
		gain = nil
		board.Visible = false
		Victory.stop()
	end
end


make("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, mapSize), Size = UDim2.new(1, 0, 0, 36), ZIndex = 4, Parent = side }).Activated:Connect(function()
	if frontOk() then
		pick.point = if pick.point == "FRONT" then "HOME" else "FRONT"
	elseif mode().free and pick.class == "jet" then
		pick.point = if pick.point == "AIR" then "HOME" else "AIR"
	end
end)

-- drag anywhere on the backdrop to walk around the machine
local dragging = nil
make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = -1, Parent = deploy }).InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = i.Position
	end
end)
local input = game:GetService("UserInputService")
input.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		Showroom.drag = math.clamp((dragging.X - i.Position.X) * 0.0016, -0.08, 0.08)
		dragging = i.Position
	end
end)
input.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = nil
	end
end)
Controls.on("Menu", function(d)
	if d and not M.wasEnding then
		if Armory.isOpen() then
			Armory.close()
		elseif M.modal then
			closeModal()
		else
			M.pause()
		end
	end
end)
_ = gui

return M
