--!nonstrict
-- Live instruments on the panel in front of the pilot: attitude, navigation, systems.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local WDefs = require(Shared.Defs.Weapons)
local Canvas = require(script.Parent.Canvas)
local View = require(script.Parent.View)
local Pilot = require(script.Parent.Pilot)
local C = {}
local S = Config.STUDS_PER_M
local rgb = Color3.fromRGB
local GREEN, CYAN, AMBER, WHITE, RED = rgb(110, 240, 150), rgb(110, 210, 235), rgb(255, 184, 76), rgb(226, 232, 226), rgb(255, 82, 66)
local W, H = 900, 300
local panel, gui, G, sky, ladder
local at = 0

local function build()
	panel = Instance.new("Part")
	panel.Name = "Instruments"
	panel.Anchored, panel.CanCollide, panel.CanQuery, panel.CanTouch, panel.CastShadow, panel.Transparency = true, false, false, false, false, 1
	panel.Parent = workspace
	gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(W, H)
	gui.LightInfluence = 0.1
	gui.Brightness = 1.6
	gui.Adornee = panel
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- attitude ball lives in a clipped tile under the drawn symbology
	local tile = Instance.new("Frame")
	tile.Size, tile.Position = UDim2.fromOffset(280, 280), UDim2.fromOffset(10, 10)
	tile.ClipsDescendants = true
	tile.BorderSizePixel = 0
	tile.BackgroundColor3 = rgb(8, 12, 12)
	tile.Parent = gui
	sky = Instance.new("Frame")
	sky.AnchorPoint, sky.Size, sky.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(700, 1400), UDim2.fromOffset(140, 140)
	sky.BorderSizePixel = 0
	sky.BackgroundColor3 = WHITE
	sky.Parent = tile
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(30, 84, 150)), ColorSequenceKeypoint.new(0.498, rgb(92, 160, 214)), ColorSequenceKeypoint.new(0.502, rgb(130, 88, 48)), ColorSequenceKeypoint.new(1, rgb(62, 40, 24)) })
	g.Parent = sky
	ladder = Instance.new("Frame")
	ladder.BackgroundTransparency = 1
	ladder.Size = UDim2.fromScale(1, 1)
	ladder.Parent = sky
	for p = -60, 60, 10 do
		if p ~= 0 then
			local l = Instance.new("Frame")
			l.AnchorPoint, l.BorderSizePixel, l.BackgroundColor3 = Vector2.new(0.5, 0.5), 0, WHITE
			l.Size, l.Position = UDim2.fromOffset(if p % 20 == 0 then 96 else 52, 2), UDim2.new(0.5, 0, 0.5, -p * 4)
			l.Parent = ladder
		end
	end
	for i = 1, 2 do
		local f = Instance.new("Frame")
		f.Size, f.Position = UDim2.fromOffset(280, 280), UDim2.fromOffset(10 + i * 300, 10)
		f.BorderSizePixel, f.BackgroundColor3 = 0, rgb(7, 12, 11)
		f.Parent = gui
	end
	local layer = Instance.new("Frame")
	layer.BackgroundTransparency, layer.Size, layer.ZIndex = 1, UDim2.fromScale(1, 1), 3
	layer.Parent = gui
	G = Canvas.new(layer)
end

function C.update(_dt: number)
	local h = Pilot.hud
	local v = h.view
	local on = v and h.fp and h.driver and v.ready and v.template.attach.panel ~= nil and not v.dead and Pilot.view == v
	if not on then
		if gui then
			gui.Enabled = false
		end
		return
	end
	if not panel then
		build()
	end
	gui.Enabled = true
	local cf, a = v:point("panel")
	local size = a.size or { 0.9, 0.3 }
	panel.Size = Vector3.new(size[1] * S * 0.97, size[1] * S * 0.97 * H / W, 0.02)
	panel.CFrame = cf * CFrame.new(0, 0, -0.03)
	if os.clock() - at < 1 / 30 then
		return
	end
	at = os.clock()
	local root = v.cf
	local speed = v.vel.Magnitude
	local pitch = math.asin(math.clamp(root.LookVector.Y, -1, 1))
	local bank = math.atan2(-root.RightVector.Y, root.UpVector.Y)
	sky.Rotation = -math.deg(bank)
	local off = math.deg(pitch) * 4
	sky.Position = UDim2.fromOffset(140 + math.sin(bank) * off, 140 + math.cos(bank) * off)
	G:begin()
	-- 1: attitude
	G:line(80, 150, 125, 150, 4, AMBER)
	G:line(175, 150, 220, 150, 4, AMBER)
	G:dot(150, 150, 4, AMBER)
	G:text(24, 32, string.format("%d", speed * (if v.d.air then Config.KMH else 1.2)), 26, WHITE, 0, Canvas.BOLD)
	G:text(276, 32, string.format("%d", (root.Y - Pilot.world.sea) * 3), 26, WHITE, 1, Canvas.BOLD)
	G:text(150, 270, string.format("%03d", math.deg(math.atan2(root.LookVector.X, -root.LookVector.Z)) % 360), 24, WHITE, 0.5, Canvas.BOLD)
	-- 2: tactical
	local cx, cy, r = 450, 160, 118
	G:ring(cx, cy, r, 2, GREEN, 0.4)
	G:ring(cx, cy, r / 2, 1, GREEN, 0.7)
	G:line(cx, cy - 8, cx, cy + 8, 3, WHITE)
	G:line(cx - 7, cy + 2, cx + 7, cy + 2, 3, WHITE)
	local head = math.atan2(root.LookVector.X, -root.LookVector.Z)
	local cc, ss = math.cos(head), math.sin(head)
	local range = if v.d.class == "jet" then 4200 else 1800
	for o in View.list do
		if o ~= v and o.id ~= 0 and not o.dead and (o.team == v.team or o.seen) then
			local d = o.pos - v.pos
			local x, y = (d.X * cc - d.Z * ss) / range * r, (d.X * ss + d.Z * cc) / range * r
			if x * x + y * y < r * r then
				local col = if o.team == v.team then CYAN else RED
				if o.d.air then
					G:diamond(cx + x, cy + y, 7, 2, col)
				else
					G:rect(cx + x - 4, cy + y - 4, 8, 8, col)
				end
			end
		end
	end
	for _, z in game.ReplicatedStorage.Match:GetChildren() do
		if z:IsA("Configuration") then
			local d = z:GetAttribute("Position") - v.pos
			local x, y = (d.X * cc - d.Z * ss) / range, (d.X * ss + d.Z * cc) / range
			local m = math.max(math.sqrt(x * x + y * y), 1)
			G:text(cx + x / m * r, cy + y / m * r, z.Name, 18, GREEN, 0.5, Canvas.BOLD)
		end
	end
	G:text(324, 28, "NAV", 16, GREEN, 0)
	-- 3: systems
	local x = 628
	local u = h.sim and h.sim.u or {}
	local rpm = v.rpm
	G:text(x, 28, if v.d.air then "ENG" else "DRV", 16, GREEN, 0)
	for i = 0, 1 do
		local bx = x + i * 40
		G:box(bx, 48, 24, 110, 2, GREEN, 0.4)
		G:rect(bx, 48 + 110 * (1 - rpm), 24, 110 * rpm, if rpm > 0.96 then AMBER else GREEN, 0.15)
	end
	G:text(x + 32, 174, string.format("%d%%", rpm * 100), 18, GREEN, 0.5, Canvas.BOLD)
	if v.d.class == "jet" then
		G:text(x, 206, "GEAR", 15, if v.gear > 0.98 then GREEN elseif v.gear < 0.02 then rgb(90, 110, 100) else AMBER, 0)
		G:text(x, 228, "FLAP", 15, if (u.flaps or 0) > 0.5 then GREEN else rgb(90, 110, 100), 0)
	end
	local hp = (v.model:GetAttribute("Health") or 0) / (v.model:GetAttribute("MaxHealth") or 1)
	G:text(x, 262, if hp < 0.3 then "FIRE" elseif hp < 0.6 then "CAUTION" else "NORMAL", 17, if hp < 0.3 then RED elseif hp < 0.6 then AMBER else GREEN, 0, Canvas.BOLD)
	for i, w in v.d.weapons do
		local y = 34 + i * 26
		local sel = h.weapon == i
		if sel then
			G:rect(x + 94, y - 11, 164, 22, GREEN, 0.75)
		end
		local short = string.match(WDefs[w[1]].name, "^%S+") or ""
		G:text(x + 100, y, short, 15, if sel then WHITE else GREEN, 0)
		G:text(x + 252, y, tostring(v.model:GetAttribute("Ammo" .. i) or 0), 16, if sel then WHITE else GREEN, 1, Canvas.BOLD)
	end
	G:finish()
end

return C
