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
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local T = {}
local N = 256
local HALF = Config.MAP_HALF
local TONE = {
	Grass = { 86, 94, 62 }, LeafyGrass = { 72, 84, 52 }, Ground = { 118, 104, 74 }, Mud = { 88, 76, 58 }, Sand = { 176, 158, 116 }, Sandstone = { 150, 122, 88 }, Rock = { 104, 102, 98 }, Slate = { 92, 94, 96 }, Snow = { 206, 214, 218 }, Ice = { 150, 178, 190 }, Asphalt = { 58, 60, 60 },
}
local current, content, busy = nil, nil, nil
local images = {}

local function paint(world)
	local buf = buffer.create(N * N * 4)
	local step = HALF * 2 / N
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
				r, g, b = 64 - 30 * d, 88 - 34 * d, 98 - 28 * d
			else
				local c = TONE[world:material(x, z, h, math.sqrt(dx * dx + dz * dz) / step, pad, road)] or TONE.Grass
				local s = math.clamp(1 + (dx + dz) / step * 0.6, 0.66, 1.26) * 0.86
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
	task.spawn(function()
		local buf = paint(world)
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
		for v in View.list do
			if v.id ~= 0 and not v.dead and v.team == side and (v.model:GetAttribute("Pilot") or 0) ~= 0 then
				local x, y = at(v.pos)
				local mine = v.id == me:GetAttribute("Vehicle")
				local l = v.cf.LookVector
				local k = if big then 9 else 6
				G:line(x - l.X * k * 0.6, y - l.Z * k * 0.6, x + l.X * k, y + l.Z * k, if mine then 4 else 2.5, if mine then Ui.AMBER else Hud.teamColor(side))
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
