--!nonstrict
-- Keyboard + mouse, gamepad and touch, reduced to one intent table per frame.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Settings = require(script.Parent.Settings)
local C = {}
local K = Enum.KeyCode

C.aim = Vector2.zero -- accumulated look delta since last poll (radians)
C.move = Vector2.zero -- x right, y forward
C.rudder = 0
C.lift = 0 -- throttle / collective change
C.fire = false
C.zoom = false
C.free = false
C.device = if Settings.touch then "touch" else "keyboard"
C.enabled = false -- gameplay input on; menus switch it off
C.stick = Vector2.zero -- touch virtual stick, written by the touch layer
C.touchThrottle = nil
C.touchFire, C.touchBrake, C.touchZoom, C.touchLaunch, C.touchSprint, C.touchJump = false, false, false, false, false, false
C.launch, C.jump, C.airbrake, C.wheel = false, false, false, 0

local handlers = {}
function C.on(name: string, fn)
	handlers[name] = handlers[name] or {}
	table.insert(handlers[name], fn)
end
function C.emit(name: string, ...)
	for _, f in handlers[name] or {} do
		f(...)
	end
end

-- action -> {keyboard, gamepad}. Every one of them can be changed in the settings.
-- The held ones (fire, aim, sprint...) are read in poll, the others call their handlers.
C.DEFAULT = {
	Weapon1 = { K.One }, Weapon2 = { K.Two }, Weapon3 = { K.Three }, Weapon4 = { K.Four }, Weapon5 = { K.Five },
	NextWeapon = { K.Z, K.ButtonY }, Flares = { K.F, K.ButtonB }, Gear = { K.G, K.DPadDown }, Flaps = { K.H, K.DPadUp }, Camera = { K.V, K.ButtonR3 },
	Exit = { K.X, K.ButtonSelect }, Enter = { K.E, K.ButtonX }, Reload = { K.R, K.ButtonL3 }, Map = { K.M, K.DPadRight }, Lock = { K.T, K.DPadLeft }, Engine = { K.I },
	Scores = { K.Tab }, Instructor = { K.N }, Menu = { K.P, K.ButtonStart }, Seat = { K.J }, Streak = { K.K, K.ButtonL1 },
	Fire = { K.Unknown, K.ButtonR2 }, Aim = { K.Unknown, K.ButtonL2 }, Up = { K.LeftShift, K.ButtonR1 }, Down = { K.LeftControl, K.ButtonL1 }, Brake = { K.B }, Look = { K.C },
	Crouch = { K.C, K.ButtonR3 },
}
-- what the settings list, in order: {action, what it does}
C.NAMES = {
	{ "Fire", "Fire" }, { "Aim", "Aim, gunner's sight" }, { "Up", "Sprint, throttle up, climb" }, { "Crouch", "Crouch, slide out of a sprint" }, { "Down", "Throttle down, descend" }, { "Enter", "Get in and out, throw grenade" }, { "Reload", "Reload, repair, turn a piece" },
	{ "Flares", "Melee attack, flares, smoke screen" }, { "Lock", "Emote, next piece, laser point" }, { "Streak", "Killstreak" }, { "NextWeapon", "Next weapon" }, { "Weapon1", "Weapon 1" }, { "Weapon2", "Weapon 2" }, { "Weapon3", "Weapon 3" }, { "Weapon4", "Weapon 4, hammer" }, { "Weapon5", "Weapon 5" },
	{ "Gear", "Grenade, landing gear" }, { "Flaps", "Smoke grenade, flaps" }, { "Exit", "Get out, bail out" }, { "Camera", "Change the view" }, { "Look", "Look around freely" }, { "Brake", "Airbrake, wheel brakes" }, { "Seat", "Take the controls" }, { "Engine", "Engines on and off" }, { "Instructor", "Flight assistant" }, { "Map", "Map" }, { "Scores", "Scoreboard" }, { "Menu", "Menu" },
}
C.BINDS = {}
C.LABEL = {}
local byKey = {} :: any
local SHORT = { One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0", LeftShift = "Shift", LeftControl = "Ctrl", LeftAlt = "Alt", Unknown = "Mouse" }
function C.keyName(k): string
	return if not k then "none" else SHORT[k.Name] or (string.gsub(string.gsub(k.Name, "^Button", ""), "^DPad", "Pad "))
end
local function index()
	table.clear(byKey)
	for name, b in C.DEFAULT do
		local now = C.BINDS[name]
		C.LABEL[name] = C.keyName(now[1])
		for i = 1, 2 do
			local k = now[i]
			if k and k ~= K.Unknown then
				byKey[k] = byKey[k] or {}
				table.insert(byKey[k], name)
			end
		end
		_ = b
	end
end
-- what the player has changed, for his profile: {["key.Flares"] = "Q", ["pad.Flares"] = "ButtonB"}
function C.prefs(): { [string]: string }
	local out = {}
	for name, b in C.DEFAULT do
		for i, tag in { "key.", "pad." } do
			local now = C.BINDS[name][i]
			if now ~= b[i] then
				out[tag .. name] = if now then now.Name else ""
			end
		end
	end
	return out
end
function C.load(prefs)
	for name, b in C.DEFAULT do
		C.BINDS[name] = { b[1], b[2] }
		for i, tag in { "key.", "pad." } do
			local s = prefs and prefs[tag .. name]
			if type(s) == "string" then
				local ok, k = pcall(function()
					return (K :: any)[s]
				end)
				C.BINDS[name][i] = if ok and s ~= "" then k else nil
			end
		end
	end
	index()
end
C.load(nil)
-- i: 1 keyboard, 2 gamepad. An action that had the key takes the old one in exchange.
local FIXED = { [K.W] = true, [K.A] = true, [K.S] = true, [K.D] = true, [K.Space] = true, [K.ButtonA] = true, [K.Escape] = true, [K.Slash] = true, [K.Thumbstick1] = true, [K.Thumbstick2] = true, [K.Unknown] = true }
local TWICE = { StreakDown = true, CrouchLook = true, CrouchCamera = true, CrouchDown = true }
function C.rebind(name: string, i: number, k): boolean
	local pad = string.match(k.Name, "^Button") ~= nil or string.match(k.Name, "^DPad") ~= nil
	if FIXED[k] or pad ~= (i == 2) then
		return false
	end
	local old = C.BINDS[name][i]
	if old == k then
		return true
	end
	for other, b in C.BINDS do
		-- some keys do two jobs from the start: one on foot, one at the controls
		if other ~= name and b[i] == k and not (TWICE[name .. other] or TWICE[other .. name]) then
			b[i] = old
		end
	end
	C.BINDS[name][i] = k
	index()
	return true
end
-- the next key goes to fn instead of the game: for the settings
C.capture = nil :: any
local function down(name: string): boolean
	local b = C.BINDS[name]
	return (b[1] ~= nil and C.held[b[1]] == true) or (b[2] ~= nil and C.held[b[2]] == true)
end

local held = {}
C.held = held
local pad = { l = Vector2.zero, r = Vector2.zero, lt = 0, rt = 0 }
local wheel = 0

local function curve(v: Vector3): Vector2
	local p = Vector2.new(v.X, v.Y)
	local m = p.Magnitude
	if m < 0.14 then
		return Vector2.zero
	end
	return p / m * math.min(1, (m - 0.14) / 0.82) ^ 1.6
end

UserInputService.InputBegan:Connect(function(i, processed)
	if i.UserInputType == Enum.UserInputType.Gamepad1 then
		C.device = "gamepad"
	elseif i.UserInputType == Enum.UserInputType.Keyboard or i.UserInputType == Enum.UserInputType.MouseButton1 then
		C.device = "keyboard"
	end
	-- Roblox calls a key "processed" as soon as any of its own scripts listens to it, walking and
	-- the camera included. The game's keys have to work all the same: only typing, and picking
	-- menu buttons with a gamepad, take them away.
	local typing = i.UserInputType == Enum.UserInputType.Keyboard and UserInputService:GetFocusedTextBox() ~= nil
	local picking = i.UserInputType == Enum.UserInputType.Gamepad1 and GuiService.SelectedObject ~= nil
	local clicking = processed and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2)
	if C.capture and i.KeyCode ~= K.Unknown then
		local f = C.capture
		f(i.KeyCode)
		return
	end
	if typing or picking or clicking then
		return
	end
	held[i.KeyCode] = true
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		held.lmb = true
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
		held.rmb = true
	end
	for _, name in (byKey[i.KeyCode] or {}) :: { string } do
		C.emit(name, true)
	end
	if i.KeyCode == K.LeftControl then -- most people reach for this one
		C.emit("Crouch", true)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	held[i.KeyCode] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		held.lmb = nil
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
		held.rmb = nil
	end
	for _, name in (byKey[i.KeyCode] or {}) :: { string } do
		C.emit(name, false)
	end
	if i.KeyCode == K.LeftControl then
		C.emit("Crouch", false)
	end
	if i.KeyCode == K.Thumbstick1 then
		pad.l = Vector2.zero
	elseif i.KeyCode == K.Thumbstick2 then
		pad.r = Vector2.zero
	elseif i.KeyCode == K.ButtonL2 then
		pad.lt = 0
	elseif i.KeyCode == K.ButtonR2 then
		pad.rt = 0
	end
end)
UserInputService.InputChanged:Connect(function(i, processed)
	if i.UserInputType == Enum.UserInputType.MouseMovement then
		if C.enabled then
			C.aim += Vector2.new(i.Delta.X, i.Delta.Y) * 0.0032 * Settings.get("sensitivity")
		end
	elseif i.UserInputType == Enum.UserInputType.MouseWheel then
		if not processed then
			wheel += i.Position.Z
		end
	elseif i.KeyCode == K.Thumbstick1 then
		pad.l = curve(i.Position)
	elseif i.KeyCode == K.Thumbstick2 then
		pad.r = curve(i.Position)
	elseif i.KeyCode == K.ButtonL2 then
		pad.lt = i.Position.Z
	elseif i.KeyCode == K.ButtonR2 then
		pad.rt = i.Position.Z
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(held)
end)

local function key(k): number
	return if held[k] then 1 else 0
end

-- dragging anywhere that is not a control turns the camera / aim on touch screens
function C.touchLook(delta: Vector2)
	C.aim += delta * 0.0056 * Settings.get("sensitivity")
end

-- the triggers count from half way, whatever they are used for
local function trigger(name: string): boolean
	local b = C.BINDS[name]
	if b[2] == K.ButtonR2 then
		return pad.rt > 0.5 or (b[1] ~= nil and held[b[1]] == true and b[1] ~= K.Unknown)
	elseif b[2] == K.ButtonL2 then
		return pad.lt > 0.5 or (b[1] ~= nil and held[b[1]] == true and b[1] ~= K.Unknown)
	end
	return (b[1] ~= K.Unknown and b[1] ~= nil and held[b[1]] == true) or (b[2] ~= nil and held[b[2]] == true)
end

function C.poll(dt: number)
	if not C.enabled then
		C.aim, C.move, C.rudder, C.lift, C.fire, C.zoom, C.wheel = Vector2.zero, Vector2.zero, 0, 0, false, false, 0
		wheel = 0
		return
	end
	local p = pad
	C.aim += Vector2.new(p.r.X, -p.r.Y) * dt * 2.3 * Settings.get("sensitivity")
	local m = Vector2.new(key(K.D) - key(K.A), key(K.W) - key(K.S)) + p.l + C.stick
	C.move = if m.Magnitude > 1 then m.Unit else m
	C.rudder = key(K.E) - key(K.Q)
	C.lift = (if down("Up") or C.touchSprint then 1 else 0) - (if down("Down") then 1 else 0)
	C.jump = held[K.Space] == true or held[K.ButtonA] == true or C.touchBrake or C.touchJump
	C.launch = held[K.Space] == true or held[K.ButtonA] == true or C.touchLaunch
	C.fire = held.lmb == true or trigger("Fire") or C.touchFire
	C.zoom = held.rmb == true or trigger("Aim") or C.touchZoom
	C.free = down("Look") or held[K.LeftAlt] == true
	C.airbrake = down("Brake") or C.touchBrake
	C.wheel = wheel
	wheel = 0
end

function C.take(): Vector2
	local a = C.aim
	C.aim = Vector2.zero
	return a
end

return C
