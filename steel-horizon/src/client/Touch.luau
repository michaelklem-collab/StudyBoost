--!nonstrict
-- Phone and tablet controls: stick, throttle lever, and only the buttons the ride needs.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Ui = require(script.Parent.Ui)
local Controls = require(script.Parent.Controls)
local Pilot = require(script.Parent.Pilot)
local T = {}
T.last = nil :: any
T.tool = false -- the soldier holds his hammer
T.sig = nil :: string?
local make = Ui.make
local me = game:GetService("Players").LocalPlayer
if not Ui.touch then
	T.update = function(_mode) end
	return T
end

local gui, stage = Ui.screen("Touch", 6)
gui.Enabled = false
local function round(parent, size, pos, text, z)
	local b = make("TextButton", { Text = text, AutoButtonColor = false, FontFace = Ui.BOLD, TextSize = math.floor(size * 0.2), TextColor3 = Ui.BONE, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), ZIndex = z or 2, Parent = parent }, {
		make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		make("UIStroke", { Color = Ui.BONE, Transparency = 0.55, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	return b
end

-- stick ---------------------------------------------------------------------------
local base = round(stage, 150, UDim2.new(0, 130, 1, -120), "", 2)
local knob = round(base, 62, UDim2.fromScale(0.5, 0.5), "", 3)
knob.BackgroundColor3, knob.BackgroundTransparency, knob.Active = Ui.BONE, 0.6, false
local stickInput, lever, looks = nil, nil, {}

local function scale(): number
	return stage.UIScale.Scale
end
for _, b in { base, knob } do -- a thumb lands on the knob as often as beside it
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			stickInput = i
		end
	end)
end

-- throttle / collective lever ---------------------------------------------------------
local rail = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 246, 1, -42), Size = UDim2.fromOffset(44, 200), Parent = stage })
local fill = make("Frame", { BackgroundColor3 = Ui.AMBER, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Parent = rail })
rail.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then
		lever = i
	end
end)

local function setLever(y: number)
	local f = math.clamp((rail.AbsolutePosition.Y + rail.AbsoluteSize.Y - y) / rail.AbsoluteSize.Y, 0, 1)
	Controls.touchThrottle = f
	fill.Size = UDim2.fromScale(1, f)
end

UserInputService.TouchMoved:Connect(function(i, _)
	if i == stickInput then
		local c = base.AbsolutePosition + base.AbsoluteSize / 2
		local d = Vector2.new(i.Position.X, i.Position.Y) - c
		local r = 58 * scale()
		local m = math.min(d.Magnitude, r)
		local v = if d.Magnitude > 0 then d.Unit * m / r else Vector2.zero
		knob.Position = UDim2.new(0.5, v.X * 58, 0.5, v.Y * 58)
		Controls.stick = Vector2.new(v.X, -v.Y)
	elseif i == lever then
		setLever(i.Position.Y)
	elseif looks[i] then
		Controls.touchLook(Vector2.new(i.Delta.X, i.Delta.Y))
	end
end)
UserInputService.TouchStarted:Connect(function(i, processed)
	if not processed and i ~= stickInput and i ~= lever then
		looks[i] = true
	end
end)
UserInputService.TouchEnded:Connect(function(i)
	looks[i] = nil
	if i == stickInput then
		stickInput = nil
		knob.Position = UDim2.fromScale(0.5, 0.5)
		Controls.stick = Vector2.zero
	elseif i == lever then
		lever = nil
		local v = Pilot.view
		if v and v.d.class == "heli" then -- a collective springs back to hover
			Controls.touchThrottle = 0.5
			fill.Size = UDim2.fromScale(1, 0.5)
		end
	end
end)

-- buttons --------------------------------------------------------------------------------
local AIR, GROUND, FOOT, ALL, TOOL = 1, 2, 4, 15, 8 -- TOOL: on foot with the hammer out
local buttons = {}
local function hold(field, text, size, x, y, show)
	local b = round(stage, size, UDim2.new(1, x, 1, y), text)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			Controls[field] = true
			b.BackgroundTransparency = 0.2
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			Controls[field] = false
			b.BackgroundTransparency = 0.55
		end
	end)
	table.insert(buttons, { b = b, show = show })
end
local function tap(action, text, size, x, y, show, class, need)
	local b = round(stage, size, UDim2.new(1, x, 1, y), text)
	b.Activated:Connect(function()
		Controls.emit(action, true)
	end)
	table.insert(buttons, { b = b, show = show, class = class, need = need })
end
local function flip(field, text, size, x, y, show) -- on until tapped again
	local b = round(stage, size, UDim2.new(1, x, 1, y), text)
	b.Activated:Connect(function()
		Controls[field] = not Controls[field]
		b.BackgroundTransparency = if Controls[field] then 0.2 else 0.55
	end)
	table.insert(buttons, { b = b, show = show })
end
hold("touchFire", "FIRE", 104, -92, -112, ALL)
hold("touchLaunch", "LAUNCH", 82, -198, -76, AIR)
hold("touchZoom", "AIM", 66, -204, -170, ALL)
hold("touchBrake", "BRAKE", 66, -286, -66, AIR + GROUND)
tap("NextWeapon", "WPN", 60, -128, -218, ALL)
tap("Flares", "FLARE", 60, -52, -214, AIR + GROUND)
tap("Lock", "HOLD", 54, -276, -146, AIR, nil, "Driver")
tap("Gear", "GEAR", 50, -350, -58, AIR, "jet")
tap("Camera", "VIEW", 50, -200, -252, AIR + GROUND)
tap("Reload", "RELOAD", 60, -52, -214, FOOT)
tap("Weapon4", "HAMMER", 60, -128, -288, FOOT)
tap("Flares", "MELEE", 60, -290, -236, FOOT + TOOL)
tap("Lock", "EMOTE", 50, -366, -222, FOOT)
tap("Streak", "STRIKE", 60, -52, -356, FOOT + AIR + GROUND, nil, "Rewards")
flip("touchSprint", "RUN", 60, -366, -150, FOOT + TOOL)
hold("touchJump", "JUMP", 82, -198, -76, FOOT + TOOL)
tap("Crouch", "CROUCH", 60, -366, -76, FOOT + TOOL)
tap("Reload", "TURN", 60, -52, -214, TOOL)
tap("Lock", "PIECE", 66, -286, -152, TOOL)
tap("Exit", "REMOVE", 60, -204, -246, TOOL)
tap("Weapon1", "GUN", 60, -128, -288, TOOL)
tap("Gear", "GRENADE", 66, -286, -152, FOOT)
tap("Flaps", "SMOKE", 54, -204, -246, FOOT)
tap("Enter", "BOARD", 66, -290, -76, FOOT + TOOL)
tap("Reload", "REPAIR", 54, -350, -130, AIR + GROUND)
tap("Exit", "EXIT", 50, -134, -288, AIR + GROUND)
tap("Seat", "DRIVE", 66, -286, -152, AIR + GROUND, nil, "Passenger") -- from a passenger seat to the wheel
tap("Map", "MAP", 46, -60, -288, ALL)
tap("Menu", "II", 46, -40, -480, ALL)

function T.update(mode: string)
	local v = Pilot.view
	local bit = if mode == "foot" then (if T.tool then TOOL else FOOT) elseif v and v.d.air then AIR else GROUND
	local on = mode ~= "none" and mode ~= "lobby" and Controls.enabled
	gui.Enabled = on
	GuiService.TouchControlsEnabled = mode == "foot" or mode == "lobby"
	-- Roblox's own jump button lies under FIRE: on foot there is one of our own
	local pad = me:FindFirstChildOfClass("PlayerGui") and me.PlayerGui:FindFirstChild("TouchGui")
	local leap = pad and pad:FindFirstChild("JumpButton", true)
	if leap then
		leap.Visible = mode == "lobby"
	end
	if not on then
		return
	end
	local ready = (me:GetAttribute("Rewards") or "") ~= ""
	local passenger = v ~= nil and (me:GetAttribute("Seat") or 1) > 1
	local sig = tostring(v and v.type) .. bit .. tostring(ready) .. tostring(passenger)
	if sig == T.sig and T.last == v then
		return
	end
	T.sig = sig
	base.Visible = mode ~= "foot"
	rail.Visible = v ~= nil and v.d.air == true
	for _, e in buttons do
		e.b.Visible = bit32.band(e.show, bit) ~= 0 and (e.class == nil or (v and v.d.class == e.class)) and (e.need == nil or (e.need == "Rewards" and ready) or (e.need == "Passenger" and passenger) or (e.need == "Driver" and not passenger))
	end
	if T.last ~= v then
		T.last = v
		Controls.touchThrottle = if not v or not v.d.air then nil elseif v.d.class == "heli" then 0.5 elseif v.model:GetAttribute("Airborne") then 0.86 else 0
		fill.Size = UDim2.fromScale(1, Controls.touchThrottle or 0)
	end
end

return T
