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
C.touchFire, C.touchBrake, C.touchZoom, C.touchLaunch = false, false, false, false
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

-- action -> {keyboard, gamepad}
C.BINDS = {
	Weapon1 = { K.One }, Weapon2 = { K.Two }, Weapon3 = { K.Three }, Weapon4 = { K.Four }, Weapon5 = { K.Five },
	NextWeapon = { K.Z, K.ButtonY }, Flares = { K.F, K.ButtonB }, Gear = { K.G, K.DPadDown }, Flaps = { K.H, K.DPadUp }, Camera = { K.V, K.ButtonR3 },
	Exit = { K.X, K.ButtonSelect }, Enter = { K.E, K.ButtonX }, Reload = { K.R, K.ButtonL3 }, Map = { K.M, K.DPadRight }, Lock = { K.T, K.DPadLeft }, Engine = { K.I },
	Scores = { K.Tab }, Instructor = { K.N }, Menu = { K.P, K.ButtonStart }, Seat = { K.J },
}
C.LABEL = {}
for name, b in C.BINDS do
	C.LABEL[name] = b[1].Name:gsub("One", "1"):gsub("Two", "2"):gsub("Three", "3"):gsub("Four", "4"):gsub("Five", "5")
end
local byKey = {}
for name, b in C.BINDS do
	for _, k in b do
		byKey[k] = name
	end
end

local held = {}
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
	if typing or picking or clicking then
		return
	end
	held[i.KeyCode] = true
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		held.lmb = true
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
		held.rmb = true
	end
	local name = byKey[i.KeyCode]
	if name then
		C.emit(name, true)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	held[i.KeyCode] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		held.lmb = nil
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
		held.rmb = nil
	end
	local name = byKey[i.KeyCode]
	if name then
		C.emit(name, false)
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
	C.lift = key(K.LeftShift) - key(K.LeftControl) + key(K.ButtonR1) - key(K.ButtonL1)
	C.jump = held[K.Space] == true or held[K.ButtonA] == true or C.touchBrake
	C.launch = held[K.Space] == true or held[K.ButtonA] == true or C.touchLaunch
	C.fire = held.lmb == true or p.rt > 0.5 or C.touchFire
	C.zoom = held.rmb == true or p.lt > 0.5 or C.touchZoom
	C.free = held[K.C] == true or held[K.LeftAlt] == true
	C.airbrake = held[K.B] == true or C.touchBrake
	C.wheel = wheel
	wheel = 0
end

function C.take(): Vector2
	local a = C.aim
	C.aim = Vector2.zero
	return a
end

return C
