--!nonstrict
--!native
-- Shaded-relief map of the theatre, painted from the same function that built the terrain.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Ui = require(script.Parent.Ui)
local Canvas = require(script.Parent.Canvas)
local Style = require(game:GetService("ReplicatedStorage").Shared.Style)
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local T = {}
local N = 256
local HALF = Config.MAP_HALF
local match = ReplicatedStorage:WaitForChild("Match")
local current, content, busy = nil, nil, nil
local images = {}

local function plan(world) -- a block map from above: the colour of the top block, lighter the higher it is
	local buf = buffer.create(N * N * 4)
	local step = HALF * 2 / N
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			local x, z = -HALF + (i + 0.5) * step, -HALF + (j + 0.5) * step
			local c, y = world:paint(x, z)
			local _, y2 = world:paint(x - step * 1.5, z - step * 1.5)
			local k = math.clamp(0.72 + y * 0.022 + (if y > y2 then 0.1 elseif y < y2 then -0.16 else 0), 0.4, 1.15) * 255
			buffer.writeu32(buf, (j * N + i) * 4, 0xFF000000 + math.clamp(c.B * k // 1, 0, 255) * 65536 + math.clamp(c.G * k // 1, 0, 255) * 256 + math.clamp(c.R * k // 1, 0, 255))
		end
		if j % 32 == 31 then
			task.wait()
		end
	end
	return buf
end

local function paint(world)
	local buf = buffer.create(N * N * 4)
	local step = HALF * 2 / N
	local tone, sea = Style.ground(world.def.biome), Style.WATER -- the colours of the real ground, a little darker
	local prev = table.create(N, 0)
	local t0 = os.clock()
	for j = 0, N - 1 do
		local z = -HALF + (j + 0.5) * step
		local last = nil
		for i = 0, N - 1 do
			local x = -HALF + (i + 0.5) * step
			local h, pad, road = world:height(x, z)
			local dx, dz = h - (last or h), h - (if j == 0 then h else prev[i + 1])
			last = h
			prev[i + 1] = h
			local r, g, b
			if h < world.sea then
				local d = math.clamp((world.sea - h) / 60, 0, 1)
				local s = 0.86 - 0.3 * d
				r, g, b = sea[1] * s, sea[2] * s, sea[3] * s
			else
				local c = tone[world:material(x, z, h, math.sqrt(dx * dx + dz * dz) / step, pad, road)] or tone.Grass
				local s = math.clamp(1 + (dx + dz) / step * 0.6, 0.66, 1.26) * 0.78
				if math.abs(h % 60) < 2.2 + math.abs(dx) * 0.4 then
					s *= 0.86 -- contour every 60 studs
				end
				r, g, b = c[1] * s, c[2] * s, c[3] * s
			end
			buffer.writeu32(buf, (j * N + i) * 4, 0xFF000000 + math.clamp(b // 1, 0, 255) * 65536 + math.clamp(g // 1, 0, 255) * 256 + math.clamp(r // 1, 0, 255))
		end
		if os.clock() - t0 > 0.005 then
			task.wait()
			t0 = os.clock()
		end
	end
	return buf
end

function T.load(world)
	busy = world
	HALF = if world.voxel then world.half else Config.MAP_HALF
	task.spawn(function()
		local buf = if world.voxel then plan(world) else paint(world)
		if busy ~= world then
			return
		end
		local ok, c = pcall(function()
			local img = AssetService:CreateEditableImage({ Size = Vector2.new(N, N) })
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), buf)
			return Content.fromObject(img)
		end)
		if ok then
			current, content = world, c
			for _, i in images do
				i.ImageContent = c
			end
		end
	end)
end

-- a map widget of side `size` reference units; :draw() each frame, onPick(zoneId | "HOME")
function T.widget(parent, size: number, props, onPick)
	props.Size = UDim2.fromOffset(size, size)
	props.BackgroundColor3 = Color3.fromRGB(52, 58, 46)
	props.ClipsDescendants = true
	props.Parent = parent
	local f = Ui.make("Frame", props)
	local img = Ui.make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = f })
	if content then
		img.ImageContent = content
	end
	table.insert(images, img)
	local layer = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = f })
	local G = Canvas.new(layer)
	local hot = {}
	local w = { frame = f, pick = nil }
	local function at(p: Vector3): (number, number)
		return (p.X + HALF) / HALF / 2 * size, (p.Z + HALF) / HALF / 2 * size
	end
	function w.draw(bases, selected, available)
		G:begin()
		local me = Players.LocalPlayer
		local side = me:GetAttribute("Side")
		for k = 1, 4 do
			G:line(size * k / 5, 0, size * k / 5, size, 1, Ui.INK, 0.8)
			G:line(0, size * k / 5, size, size * k / 5, 1, Ui.INK, 0.8)
		end
		local big = size > 400
		for _, b in bases or {} do
			local x, y = at(Vector3.new(b.x, 0, b.z))
			local c = Hud.teamColor(b.team)
			G:rect(x - 7, y - 7, 14, 14, c, if b.team == side then 0 else 0.35)
			G:line(x - 5, y, x + 5, y, 2, Ui.INK)
			if selected == "HOME" and b.team == side then
				G:ring(x, y, 15, 2, Ui.AMBER)
			end
		end
		for _, z in Hud.zones() do
			local pos = z:GetAttribute("Position")
			local x, y = at(pos)
			local owner = z:GetAttribute("Owner")
			local c = if owner then Hud.teamColor(owner) else Ui.BONE
			local r = math.max((z:GetAttribute("Radius") or 200) / HALF / 2 * size, 9)
			G:ring(x, y, r, 1.5, c, 0.2, 0.78)
			G:text(x, y, z.Name, if big then 18 else 14, c, 0.5, Canvas.BOLD)
			if big then
				G:text(x, y + r + 9, z:GetAttribute("Title") or "", 13, Ui.BONE, 0.5, Ui.BODY)
			end
			if selected == z.Name then
				G:ring(x, y, r + 5, 2, Ui.AMBER)
			end
			local b = hot[z.Name]
			if onPick and not b then
				b = Ui.make("TextButton", { Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 5, Parent = f })
				hot[z.Name] = b
				b.Activated:Connect(function()
					onPick(z.Name)
				end)
			end
			if b then
				b.Position = UDim2.fromOffset(x, y)
				b.Visible = available == nil or available[z.Name] == true
			end
		end
		local cores = match:FindFirstChild("Cores")
		for _, c in if cores then cores:GetChildren() else {} do -- generators
			if (c:GetAttribute("Health") or 0) > 0 then
				local x, y = at(c:GetAttribute("Position"))
				G:bracket(x, y, if big then 9 else 6, 2, Hud.teamColor(c:GetAttribute("Side")))
				if big then
					G:text(x, y, tostring(c:GetAttribute("Index")), 13, Ui.BONE, 0.5, Canvas.BOLD)
				end
			end
		end
		for _, part in Hud.spotted do -- what the recon sweep sees
			if part.Parent then
				local x, y = at(part.Position)
				G:diamond(x, y, if big then 6 else 4, 2, Hud.teamColor(if side == "Volk" then "Sokol" else "Volk"))
			end
		end
		for _, q in Hud.strikes do -- fire missions
			local x, y = at(q.pos)
			local r = if big then 9 else 6
			G:line(x - r, y - r, x + r, y + r, 3, Hud.teamColor(q.side))
			G:line(x - r, y + r, x + r, y - r, 3, Hud.teamColor(q.side))
		end
		for v in View.list do
			if v.id ~= 0 and not v.dead and v.team == side and (v.model:GetAttribute("Pilot") or 0) ~= 0 then
				local x, y = at(v.pos)
				local mine = v.id == me:GetAttribute("Vehicle")
				local l = v.cf.LookVector
				local k = if big then 9 else 6
				G:line(x - l.X * k * 0.6, y - l.Z * k * 0.6, x + l.X * k, y + l.Z * k, if mine then 4 else 2.5, if mine then Ui.AMBER else Hud.teamColor(side))
			end
		end
		for _, m in Hud.friends() do
			local x, y = at(m.Position)
			G:dot(x, y, if big then 5 else 3.5, Hud.teamColor(side))
		end
		for _, s in { "Volk", "Sokol" } do
			local pos = match:GetAttribute("Flag" .. s) and match:GetAttribute("Flag" .. s .. "Pos")
			if pos then
				local x, y = at(pos)
				G:line(x - 4, y - 8, x - 4, y + 8, 2, Ui.BONE)
				G:rect(x - 3, y - 8, 12, 8, Hud.teamColor(s))
			end
		end
		local root = me.Character and me.Character.PrimaryPart
		if root then
			local x, y = at(root.Position)
			G:dot(x, y, 4, Ui.AMBER)
		end
		G:finish()
	end
	function w.destroy()
		local i = table.find(images, img)
		if i then
			table.remove(images, i)
		end
		f:Destroy()
	end
	return w
end

function T.ready(world): boolean
	return current == world
end

return T
