--!strict
-- Furniture, machines and things people left behind. Each is built facing -Z from the
-- floor under its middle (or from its back, for things that hang on a wall).

local CollectionService = game:GetService("CollectionService")

local M = Enum.Material
local rgb = Color3.fromRGB
local new, angles = CFrame.new, CFrame.Angles
local V = Vector3.new

local Props: { [string]: (any, Model, CFrame, any) -> () } = {}

local STEEL, DARK, WOOD, PALE = rgb(112, 116, 110), rgb(38, 40, 40), rgb(96, 68, 46), rgb(176, 168, 142)
local PAPER, RUST = rgb(196, 186, 158), rgb(110, 72, 50)

-- A little pen for drawing boxes: p(size, x, y, z, color, material, more)
local function pen(b: any, model: Model, at: CFrame)
	return function(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, material: Enum.Material?, more: any?): Part
		local cf = at * new(x, y, z)
		if more and more.r then
			cf *= angles(math.rad(more.r[1]), math.rad(more.r[2]), math.rad(more.r[3]))
		end
		local p = b:part(model, V(sx, sy, sz), cf, color, material, more and more.solid)
		if more then
			if more.shape == "tube" then
				p.Shape = Enum.PartType.Cylinder
			elseif more.shape == "ball" then
				p.Shape = Enum.PartType.Ball
			elseif more.shape == "egg" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
			if more.t then
				p.Transparency = more.t
				p.CastShadow = false
			end
			if more.name then
				p.Name = more.name
			end
		end
		return p
	end
end
local SOLID = { solid = true }

-- Something round standing up: radius, height.
local function can(p: any, r: number, h: number, x: number, y: number, z: number, color: Color3, material: Enum.Material?, solid: boolean?, name: string?): Part
	return p(h, r * 2, r * 2, x, y + h / 2, z, color, material, { shape = "tube", r = { 0, 0, 90 }, solid = solid, name = name })
end

local function papers(p: any, seed: Random, x: number, y: number, z: number, count: number)
	for _ = 1, count do
		p(0.75, 0.03, 1, x + seed:NextNumber(-0.7, 0.7), y + seed:NextNumber(0.01, 0.05), z + seed:NextNumber(-0.5, 0.5), PAPER, M.SmoothPlastic, { r = { 0, seed:NextNumber(-40, 40), 0 } })
	end
end

local function seedOf(at: CFrame): Random
	return Random.new(math.floor(math.abs(at.X * 73 + at.Z * 179)) + 5)
end

local function crt(b: any, model: Model, at: CFrame, size: number, words: string?)
	local p = pen(b, model, at)
	p(size, size * 0.84, size * 0.5, 0, size * 0.42, 0, rgb(126, 120, 102), M.SmoothPlastic)
	p(size * 0.76, size * 0.66, size * 0.5, 0, size * 0.42, size * 0.42, rgb(108, 102, 88), M.SmoothPlastic)
	p(size * 0.8, size * 0.62, 0.06, 0, size * 0.44, -size * 0.25, rgb(18, 24, 22), M.Glass, { name = "Screen" })
	if words then
		b:text(model, at * new(0, size * 0.44, -size * 0.25 - 0.06), size * 0.78, size * 0.6, words, { color = rgb(120, 220, 170), font = Enum.Font.RobotoMono, size = 13, pixels = 60, lit = 0 })
	end
end

function Props.desk(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	p(6, 0.22, 3, 0, 2.9, 0, WOOD, M.Wood, SOLID)
	p(1.5, 2.8, 2.7, 2.1, 1.4, 0, WOOD:Lerp(Color3.new(), 0.15), M.Wood, SOLID)
	p(0.2, 2.8, 2.7, -2.85, 1.4, 0, WOOD:Lerp(Color3.new(), 0.15), M.Wood, SOLID)
	p(4.2, 1.8, 0.12, -0.7, 1.9, -1.2, WOOD:Lerp(Color3.new(), 0.25), M.Wood, SOLID)
	for i = 0, 2 do
		p(1.3, 0.78, 0.1, 2.1, 0.55 + i * 0.88, 1.38, WOOD:Lerp(Color3.new(), 0.05), M.Wood)
		p(0.4, 0.08, 0.1, 2.1, 0.62 + i * 0.88, 1.46, STEEL, M.Metal)
	end
	papers(p, seed, -1.4, 3.02, 0.3, 3)
	can(p, 0.19, 0.42, -2.4, 3.01, -0.7, rgb(142, 60, 44), M.SmoothPlastic)
	if o.crt ~= false then
		crt(b, model, at * new(0.9, 3.01, -0.5) * angles(0, math.rad(188), 0), 1.7, o.crt)
		p(1.7, 0.12, 0.7, 0.8, 3.07, 0.85, rgb(120, 114, 98), M.SmoothPlastic)
	end
	if o.lamp then
		can(p, 0.35, 0.1, -2.2, 3.01, 0.2, DARK, M.Metal)
		p(0.08, 1.3, 0.08, -2.2, 3.7, 0.2, DARK, M.Metal, { r = { 12, 0, 0 } })
		p(0.7, 0.35, 0.7, -2.2, 4.35, 0.4, rgb(44, 82, 62), M.Metal)
	end
end

function Props.chair(b, model, at, _o)
	local p = pen(b, model, at)
	p(1.7, 0.2, 1.6, 0, 1.75, 0, rgb(72, 80, 74), M.Leather)
	p(1.7, 1.9, 0.18, 0, 3, 0.78, rgb(72, 80, 74), M.Leather, { r = { 8, 0, 0 } })
	for _, x in { -0.72, 0.72 } do
		for _, z in { -0.65, 0.65 } do
			p(0.12, 1.75, 0.12, x, 0.87, z, STEEL, M.Metal)
		end
	end
end

function Props.swivel(b, model, at, _o)
	local p = pen(b, model, at)
	p(1.8, 0.35, 1.8, 0, 1.9, 0, rgb(46, 42, 44), M.Fabric)
	p(1.6, 2.2, 0.28, 0, 3.4, 0.8, rgb(46, 42, 44), M.Fabric, { r = { 6, 0, 0 } })
	can(p, 0.1, 1.5, 0, 0.3, 0, DARK, M.Metal)
	for i = 0, 4 do
		p(0.16, 0.14, 1.1, math.sin(i * 1.257) * 0.5, 0.2, math.cos(i * 1.257) * 0.5, DARK, M.Metal, { r = { 0, i * 72, 0 } })
	end
end

function Props.cabinet(b, model, at, o)
	local p = pen(b, model, at)
	for i = 0, (o.n or 1) - 1 do
		local x = i * 1.75
		local color = rgb(94, 100, 88):Lerp(rgb(110, 96, 74), (i % 3) * 0.3)
		p(1.65, 5, 2.2, x, 2.5, 0, color, M.Metal, SOLID)
		for k = 0, 3 do
			local out = if (i * 3 + k) % 7 == 2 then 0.5 else 0
			p(1.5, 1.12, 0.1 + out, x, 0.65 + k * 1.22, -1.14 - out / 2, color:Lerp(Color3.new(1, 1, 1), 0.06), M.Metal)
			p(0.5, 0.1, 0.12, x, 0.85 + k * 1.22, -1.24 - out, STEEL, M.Metal)
		end
	end
end

function Props.shelf(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	local w, h = o.w or 6, o.h or 7
	for _, x in { -w / 2, w / 2 } do
		p(0.18, h, 1.7, x, h / 2, 0, STEEL, M.Metal)
	end
	p(w, h, 1.6, 0, h / 2, 0, STEEL, M.Metal, { solid = true, t = 1 }) -- the shape you bump into
	local step = h / 4
	for i = 0, 4 do
		p(w, 0.12, 1.7, 0, 0.2 + i * (h - 0.3) / 4, 0, STEEL, M.Metal)
		if i < 4 then
			local x = -w / 2 + 0.3
			while x < w / 2 - 0.5 do
				if seed:NextNumber() < 0.18 then
					x += seed:NextNumber(0.6, 1.6)
				elseif o.tapes or seed:NextNumber() < 0.55 then
					-- binders, or boxes of tape
					local wide = seed:NextNumber(0.22, 0.42)
					local tall = seed:NextNumber(1, step - 0.35)
					local tone = ({ rgb(116, 44, 36), rgb(46, 70, 66), rgb(140, 118, 74), rgb(60, 58, 56), rgb(150, 142, 118) })[seed:NextInteger(1, 5)]
					p(wide, tall, 1.2, x + wide / 2, 0.28 + i * (h - 0.3) / 4 + tall / 2, 0, tone, M.SmoothPlastic, { r = { 0, 0, seed:NextNumber(-3, 3) } })
					x += wide + 0.04
				else
					local wide = math.min(seed:NextNumber(1, 1.7), w / 2 - x)
					if wide < 0.5 then
						break
					end
					local tall = seed:NextNumber(0.6, step - 0.4)
					p(wide, tall, 1.4, x + wide / 2, 0.28 + i * (h - 0.3) / 4 + tall / 2, 0, rgb(130, 102, 68), M.Cardboard, { r = { 0, seed:NextNumber(-6, 6), 0 } })
					x += wide + 0.12
				end
			end
		end
	end
end

-- Tall enough to hide in.
function Props.locker(b, model, at, o)
	local p = pen(b, model, at)
	local color = rgb(70, 88, 84)
	p(0.14, 7.4, 2.4, -1.4, 3.7, 0, color, M.Metal, SOLID)
	p(0.14, 7.4, 2.4, 1.4, 3.7, 0, color, M.Metal, SOLID)
	p(2.9, 7.4, 0.14, 0, 3.7, 1.2, color, M.Metal, SOLID)
	p(2.9, 0.14, 2.4, 0, 7.4, 0, color, M.Metal)
	p(2.7, 7.1, 0.12, 0, 3.6, -1.16, color:Lerp(Color3.new(1, 1, 1), 0.05), M.Metal, { solid = true, name = "Front" })
	for i = 0, 4 do
		p(1.7, 0.08, 0.16, 0, 5.4 + i * 0.26, -1.18, rgb(16, 18, 18), M.Metal)
	end
	p(0.2, 0.7, 0.24, 1, 3.6, -1.25, STEEL, M.Metal)
	if o.hide then
		local use = b:use(o.hide, at * new(0, 3.4, -1.6), "Hide", { parent = model, reach = 6 })
		b.hides[o.hide] = { at = at * new(0, 3, 0), out = at * new(0, 3, -3.4), use = use, room = b:roomAt(at.Position) }
	end
end

function Props.table(b, model, at, o)
	local p = pen(b, model, at)
	local w, d = o.w or 6, o.d or 3
	local top = if o.steel then STEEL else rgb(128, 120, 100)
	p(w, 0.2, d, 0, 2.8, 0, top, if o.steel then M.Metal else M.SmoothPlastic, SOLID)
	for _, x in { -w / 2 + 0.3, w / 2 - 0.3 } do
		for _, z in { -d / 2 + 0.3, d / 2 - 0.3 } do
			p(0.18, 2.8, 0.18, x, 1.4, z, DARK, M.Metal)
		end
	end
	if o.meal then
		-- Laid for people who got up at the same moment.
		for i = 0, 1 do
			for _, z in { -0.8, 0.8 } do
				local x = (i - 0.5) * w * 0.5
				p(1.5, 0.06, 1, x, 2.93, z, rgb(150, 92, 60), M.SmoothPlastic)
				can(p, 0.38, 0.06, x - 0.2, 2.96, z, rgb(200, 196, 180), M.SmoothPlastic)
				can(p, 0.15, 0.4, x + 0.5, 2.96, z, rgb(206, 200, 184), M.SmoothPlastic)
				p(0.05, 0.03, 0.6, x + 0.24, 2.98, z, STEEL, M.Metal)
			end
		end
	end
end

function Props.bench(b, model, at, o)
	local p = pen(b, model, at)
	local w = o.w or 6
	p(w, 0.3, 1.5, 0, 1.6, 0, rgb(92, 40, 34), M.Leather, SOLID)
	p(w, 1.6, 0.3, 0, 2.7, 0.7, rgb(92, 40, 34), M.Leather)
	for _, x in { -w / 2 + 0.4, w / 2 - 0.4 } do
		p(0.2, 1.5, 1.3, x, 0.75, 0, DARK, M.Metal)
	end
end

-- A narrow bed. `made` ones have never been slept in.
function Props.bed(b, model, at, o)
	local p = pen(b, model, at)
	p(3, 0.25, 6.6, 0, 1.3, 0, STEEL, M.Metal, SOLID)
	p(2.8, 0.6, 6.4, 0, 1.75, 0, rgb(166, 160, 140), M.Fabric, SOLID)
	p(2.2, 0.35, 1.1, 0, 2.2, 2.4, rgb(196, 192, 176), M.Fabric)
	p(2.95, 0.1, 4.4, 0, 2.1, -0.9, o.blanket or rgb(84, 92, 84), M.Fabric)
	if not o.made then
		p(2.5, 0.3, 1.6, 0.2, 2.2, 0.6, o.blanket or rgb(84, 92, 84), M.Fabric, { r = { 0, 14, 5 } })
	end
	for _, z in { -3.3, 3.3 } do
		p(3, 0.12, 0.12, 0, if z > 0 then 3.6 else 2.7, z, STEEL, M.Metal)
		for i = 0, 4 do
			p(0.08, if z > 0 then 2.4 else 1.5, 0.08, -1.4 + i * 0.7, if z > 0 then 2.4 else 1.95, z, STEEL, M.Metal)
		end
	end
	for _, x in { -1.4, 1.4 } do
		for _, z in { -3.2, 3.2 } do
			p(0.14, 1.3, 0.14, x, 0.65, z, STEEL, M.Metal)
		end
	end
	if o.wires then
		-- The headband, and its leads running up to the wall.
		for i = 0, 5 do
			p(0.05, 0.05, 1.9, -0.6 + i * 0.24, 2.9, 3.1, ({ rgb(150, 50, 40), rgb(60, 90, 130), rgb(150, 130, 60) })[i % 3 + 1], M.SmoothPlastic, { r = { 38, 0, 0 } })
		end
		p(1.1, 0.14, 0.9, 0, 2.42, 2.3, rgb(206, 200, 184), M.Fabric)
	end
end

function Props.monitorrack(b, model, at, o)
	local p = pen(b, model, at)
	p(2.4, 6, 1.8, 0, 3, 0, rgb(96, 104, 96), M.Metal, SOLID)
	p(2, 1.4, 0.1, 0, 4.9, -0.94, rgb(14, 22, 20), M.Glass, { name = "Screen" })
	for i = 0, 2 do
		can(p, 0.24, 0.16, -0.65 + i * 0.65, 3.42, -0.98, DARK, M.SmoothPlastic)
	end
	p(2, 1.2, 0.1, 0, 2.3, -0.94, PAPER, M.SmoothPlastic)
	for i = 0, 5 do
		p(1.9, 0.03, 0.02, 0, 1.85 + i * 0.18, -1, rgb(70, 60, 60), M.SmoothPlastic, { r = { 0, 0, (i % 3 - 1) * 1.4 } })
	end
	if o.words then
		b:text(model, at * new(0, 4.9, -1.02), 1.9, 1.3, o.words, { color = rgb(120, 220, 170), font = Enum.Font.RobotoMono, size = 15, pixels = 50, lit = 0 })
	end
end

function Props.gurney(b, model, at, _o)
	local p = pen(b, model, at)
	p(2.6, 0.3, 6.4, 0, 2.7, 0, rgb(160, 156, 140), M.Fabric, SOLID)
	p(2.7, 0.14, 6.6, 0, 2.5, 0, STEEL, M.Metal)
	for _, z in { -1.6, 1.4 } do
		p(2.8, 0.1, 0.4, 0, 2.88, z, rgb(92, 62, 42), M.Leather)
	end
	for _, x in { -1.1, 1.1 } do
		p(0.1, 2.9, 0.1, x, 1.35, 0, STEEL, M.Metal, { r = { 48, 0, 0 } })
		p(0.1, 2.9, 0.1, x, 1.35, 0, STEEL, M.Metal, { r = { -48, 0, 0 } })
		for _, z in { -1.2, 1.2 } do
			p(0.14, 0.4, 0.4, x, 0.2, z, DARK, M.Rubber, { shape = "tube" })
		end
	end
end

function Props.drip(b, model, at, _o)
	local p = pen(b, model, at)
	can(p, 0.06, 6.2, 0, 0.2, 0, STEEL, M.Metal)
	p(1.5, 0.08, 0.1, 0, 6.3, 0, STEEL, M.Metal)
	p(0.5, 0.9, 0.2, 0.6, 5.7, 0, rgb(180, 190, 176), M.Glass, { t = 0.4 })
	p(1.6, 0.12, 0.12, 0, 0.15, 0, DARK, M.Metal)
	p(0.12, 0.12, 1.6, 0, 0.15, 0, DARK, M.Metal)
end

function Props.counter(b, model, at, o)
	local p = pen(b, model, at)
	local w = o.w or 8
	p(w, 2.9, 2.4, 0, 1.45, 0, o.color or rgb(120, 126, 112), M.Metal, SOLID)
	p(w + 0.2, 0.2, 2.6, 0, 3, 0, rgb(60, 62, 60), M.Marble, SOLID)
	for i = 0, math.floor(w / 2) - 1 do
		p(1.8, 2.3, 0.08, -w / 2 + 1 + i * 2, 1.5, -1.23, (o.color or rgb(120, 126, 112)):Lerp(Color3.new(1, 1, 1), 0.07), M.Metal)
		p(0.1, 0.5, 0.1, -w / 2 + 1.6 + i * 2, 2, -1.3, STEEL, M.Metal)
	end
	if o.sink then
		p(1.7, 0.1, 1.3, o.sink, 3.08, -0.1, rgb(24, 26, 26), M.Metal)
		p(0.1, 0.9, 0.1, o.sink, 3.5, 0.75, STEEL, M.Metal)
		p(0.1, 0.1, 0.7, o.sink, 3.9, 0.45, STEEL, M.Metal)
	end
	if o.glass then
		local seed = seedOf(at)
		for _ = 1, 6 do
			local x = seed:NextNumber(-w / 2 + 0.6, w / 2 - 0.6)
			can(
				p,
				seed:NextNumber(0.12, 0.26),
				seed:NextNumber(0.5, 1.1),
				x,
				3.1,
				seed:NextNumber(0, 0.8),
				({ rgb(120, 146, 130), rgb(130, 96, 50), rgb(150, 160, 156) })[seed:NextInteger(1, 3)],
				M.Glass
			).Transparency =
				0.35
		end
	end
end

function Props.reception(b, model, at, _o)
	local p = pen(b, model, at)
	p(13, 3.6, 0.6, 0, 1.8, -1.6, rgb(74, 50, 36), M.WoodPlanks, SOLID)
	p(13.4, 0.25, 1.4, 0, 3.7, -1.5, rgb(44, 32, 26), M.Marble, SOLID)
	p(13, 0.2, 2.4, 0, 2.8, 0, WOOD, M.Wood, SOLID)
	for _, x in { -6.3, 6.3 } do
		p(0.6, 3.6, 4, x, 1.8, 0.2, rgb(74, 50, 36), M.WoodPlanks, SOLID)
	end
	crt(b, model, at * new(-2.6, 2.9, 0) * angles(0, math.pi, 0), 1.7, "NIGHT SHIFT\n\n03:17\n\nSIGNED IN  41\nSIGNED OUT  0")
	papers(p, seedOf(at), 1.6, 2.92, 0, 4)
	-- A bell, for service.
	can(p, 0.3, 0.12, 3.6, 3.83, -1.5, rgb(150, 124, 66), M.Metal)
	p(0.5, 0.36, 0.5, 3.6, 4.02, -1.5, rgb(170, 142, 76), M.Metal, { shape = "ball" })
end

function Props.vending(b, model, at, _o)
	local p = pen(b, model, at)
	p(3.4, 7.2, 2.6, 0, 3.6, 0, rgb(120, 42, 34), M.Metal, SOLID)
	p(2.1, 4.8, 0.1, -0.4, 4.4, -1.33, rgb(26, 30, 30), M.Glass)
	for i = 0, 3 do
		p(2, 0.06, 0.3, -0.4, 2.6 + i * 1.05, -1.28, STEEL, M.Metal)
		for k = 0, 3 do
			if (i * 3 + k) % 4 ~= 1 then
				p(0.34, 0.6, 0.2, -1.1 + k * 0.48, 2.95 + i * 1.05, -1.3, ({ rgb(170, 130, 50), rgb(60, 90, 110), rgb(150, 60, 50) })[(i + k) % 3 + 1], M.SmoothPlastic)
			end
		end
	end
	p(0.5, 1, 0.1, 1.2, 4.6, -1.34, DARK, M.SmoothPlastic)
	p(2.1, 0.7, 0.1, -0.4, 1.2, -1.34, rgb(18, 18, 18), M.SmoothPlastic)
	b:text(model, at * new(0, 6.95, -1.36), 3, 0.5, "HOT DRINKS", { color = rgb(230, 214, 180), size = 18 })
end

function Props.fridge(b, model, at, _o)
	local p = pen(b, model, at)
	p(2.8, 6.6, 2.6, 0, 3.3, 0, rgb(168, 164, 146), M.Metal, SOLID)
	p(2.7, 4.2, 0.2, 0, 2.3, -1.38, rgb(178, 174, 156), M.Metal)
	p(2.7, 1.9, 0.2, 0, 5.5, -1.38, rgb(178, 174, 156), M.Metal)
	p(0.12, 1.4, 0.2, 1, 3, -1.55, STEEL, M.Metal)
	p(0.12, 0.8, 0.2, 1, 5.3, -1.55, STEEL, M.Metal)
	p(0.8, 1, 0.03, -0.5, 5.5, -1.5, PAPER, M.SmoothPlastic, { r = { 0, 0, -5 } })
end

function Props.clock(b, model, at, o)
	local p = pen(b, model, at)
	p(0.3, 2, 2, 0, 0, 0.05, DARK, M.Metal, { shape = "tube", r = { 0, 90, 0 } })
	local face = p(0.1, 1.76, 1.76, 0, 0, -0.1, rgb(206, 200, 178), M.SmoothPlastic, { shape = "tube", r = { 0, 90, 0 }, name = "Face" })
	face.CastShadow = false
	for i = 0, 11 do
		local a = math.rad(i * 30)
		p(0.06, if i % 3 == 0 then 0.26 else 0.14, 0.03, math.sin(a) * 0.72, math.cos(a) * 0.72, -0.17, DARK, M.SmoothPlastic, { r = { 0, 0, -i * 30 } })
	end
	local h, m = o.hour or 3, o.minute or 17
	-- Clockwise when looked at, which is from the front.
	for _, hand in { { (h % 12 + m / 60) * 30, 0.42, 0.09 }, { m * 6, 0.66, 0.06 } } do
		local a = math.rad(hand[1])
		p(
			hand[3],
			hand[2],
			0.03,
			-math.sin(a) * hand[2] / 2,
			math.cos(a) * hand[2] / 2,
			-0.19,
			rgb(20, 20, 20),
			M.SmoothPlastic,
			{ r = { 0, 0, hand[1] }, name = if hand[2] > 0.5 then "Minute" else "Hour" }
		)
	end
end

function Props.sign(b, model, at, o)
	local p = pen(b, model, at)
	local w, h = o.w or 4, o.h or 1
	p(w + 0.15, h + 0.15, 0.08, 0, 0, 0, o.edge or rgb(40, 44, 42), M.Metal)
	b:text(model, at * new(0, 0, -0.07), w, h, o.words, { paper = o.paper or rgb(38, 58, 54), color = o.color, size = o.size or 26, font = o.font, tilt = o.tilt, lit = o.lit })
end

function Props.notices(b, model, at, _o)
	local p = pen(b, model, at)
	p(5.4, 3.4, 0.12, 0, 0, 0, rgb(130, 96, 62), M.Cardboard)
	for _, s in { { 5.6, 0.2, 0, 1.75 }, { 5.6, 0.2, 0, -1.75 }, { 0.2, 3.6, 2.75, 0 }, { 0.2, 3.6, -2.75, 0 } } do
		p(s[1], s[2], 0.2, s[3], s[4], 0, rgb(66, 48, 34), M.Wood)
	end
	local seed = seedOf(at)
	for i = 0, 7 do
		p(
			seed:NextNumber(0.7, 1),
			seed:NextNumber(0.8, 1.2),
			0.03,
			-2 + (i % 4) * 1.3,
			0.75 - (i // 4) * 1.4,
			-0.09,
			({ PAPER, rgb(186, 176, 120), rgb(150, 166, 160) })[i % 3 + 1],
			M.SmoothPlastic,
			{ r = { 0, 0, seed:NextNumber(-7, 7) } }
		)
	end
end

-- Watches whatever room it hangs in. `id` gives it a place on the monitors.
function Props.camera(b, model, at, o)
	local p = pen(b, model, at)
	p(0.5, 0.9, 0.3, 0, 0, 0.05, DARK, M.Metal)
	p(0.16, 0.16, 0.9, 0, -0.1, -0.5, DARK, M.Metal)
	p(0.7, 0.6, 1.4, 0, -0.35, -1.2, rgb(136, 134, 122), M.Metal, { r = { -24, 0, 0 } })
	p(0.3, 0.42, 0.42, 0, -0.68, -1.88, rgb(12, 14, 16), M.Glass, { shape = "tube", r = { 0, 90, 24 } })
	local eye = p(0.1, 0.1, 0.1, 0.24, -0.42, -1.9, rgb(255, 40, 30), M.Neon, { name = "Eye" })
	eye.CastShadow = false
	if o.id then
		b.feeds = b.feeds or {}
		table.insert(b.feeds, { id = o.id, name = o.name, at = at * new(0, -0.5, -2) * angles(math.rad(o.down or -24), 0, 0) })
	end
end

function Props.vent(b, model, at, o)
	local p = pen(b, model, at)
	p(3.2, 2.4, 0.16, 0, 0, 0, rgb(8, 8, 8), M.Metal)
	for i = 0, 5 do
		p(2.9, 0.12, 0.2, 0, -0.95 + i * 0.38, -0.1, STEEL, M.Metal, { r = { 30, 0, 0 } })
	end
	for _, s in { { 3.4, 0.2, 0, 1.2 }, { 3.4, 0.2, 0, -1.2 }, { 0.2, 2.6, 1.6, 0 }, { 0.2, 2.6, -1.6, 0 } } do
		p(s[1], s[2], 0.3, s[3], s[4], -0.02, rgb(84, 86, 80), M.Metal)
	end
	if o.mouth then
		b.spots.vent = b.spots.vent or {}
		local room = b:roomAt((at * new(0, 0, -1)).Position)
		table.insert(b.spots.vent, { room = room.id, at = at * new(0, -at.Position.Y + b.origin.Y, -2), high = at })
	end
end

function Props.panel(b, model, at, o)
	local p = pen(b, model, at)
	p(3, 4, 0.7, 0, 0, 0.3, rgb(84, 92, 86), M.Metal)
	p(2.7, 3.7, 0.1, 0, 0, -0.08, rgb(40, 44, 42), M.Metal)
	for i = 0, 7 do
		p(0.4, 0.5, 0.2, -0.8 + (i % 4) * 0.52, 0.9 - (i // 4) * 0.8, -0.2, rgb(20, 20, 22), M.SmoothPlastic)
	end
	p(0.24, 0.9, 0.5, 0.9, -1, -0.3, rgb(150, 40, 30), M.Metal, { r = { 40, 0, 0 }, name = "Lever" })
	for i = 1, o.sockets or 0 do
		p(0.7, 0.4, 0.14, -1.1 + i * 0.85, -1.1, -0.16, rgb(12, 12, 12), M.SmoothPlastic, { name = `Socket{i}` })
	end
	p(1.6, 0.44, 0.04, 0, 1.6, -0.15, rgb(190, 150, 40), M.SmoothPlastic)
end

function Props.fuse(b, model, at, _o)
	local p = pen(b, model, at)
	p(0.9, 0.3, 0.3, 0, 0.2, 0, rgb(180, 172, 150), M.SmoothPlastic, { shape = "tube" })
	for _, x in { -0.5, 0.5 } do
		p(0.2, 0.34, 0.34, x, 0.2, 0, rgb(170, 120, 60), M.Metal, { shape = "tube" })
	end
end

function Props.keypad(b, model, at, _o)
	local p = pen(b, model, at)
	p(0.9, 1.4, 0.25, 0, 0, 0, rgb(60, 64, 62), M.Metal)
	p(0.7, 0.3, 0.05, 0, 0.45, -0.14, rgb(60, 110, 80), M.Neon, { name = "Light" })
	for i = 0, 8 do
		p(0.18, 0.16, 0.06, -0.22 + (i % 3) * 0.22, 0.12 - (i // 3) * 0.22, -0.14, PALE, M.SmoothPlastic)
	end
end

function Props.valve(b, model, at, _o)
	local p = pen(b, model, at)
	p(0.9, 0.9, 1.6, 0, 0, 0.6, RUST, M.CorrodedMetal)
	can(p, 0.16, 0.1, 0, -0.05, 0, DARK, M.Metal)
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	wheel.Parent = model
	local q = pen(b, wheel, at)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		q(0.7, 0.22, 0.22, math.cos(a) * 1.2, math.sin(a) * 1.2, -0.6, rgb(140, 40, 30), M.Metal, { r = { 0, 0, math.deg(a) + 90 } })
	end
	for i = 0, 2 do
		q(2.4, 0.16, 0.16, 0, 0, -0.6, rgb(120, 36, 28), M.Metal, { r = { 0, 0, i * 60 } })
	end
	q(0.3, 0.3, 0.9, 0, 0, -0.2, STEEL, M.Metal)
end

function Props.barrel(b, model, at, o)
	local p = pen(b, model, at)
	local color = o.color or rgb(66, 82, 78)
	can(p, 1.1, 3.4, 0, 0, 0, color, M.CorrodedMetal, true)
	for _, y in { 0.1, 1.2, 2.2, 3.25 } do
		can(p, 1.17, 0.14, 0, y, 0, color:Lerp(Color3.new(), 0.2), M.Metal)
	end
end

function Props.crate(b, model, at, o)
	local p = pen(b, model, at)
	local s = o.s or 2.6
	p(s, s, s, 0, s / 2, 0, rgb(104, 80, 54), M.WoodPlanks, SOLID)
	for _, x in { -s / 2, s / 2 } do
		for _, z in { -s / 2, s / 2 } do
			p(0.3, s + 0.06, 0.3, x, s / 2, z, rgb(74, 56, 38), M.Wood)
		end
	end
	if o.words then
		b:text(model, at * new(0, s / 2, -s / 2 - 0.05), s, s, o.words, { color = rgb(30, 26, 22), size = 22 })
	end
end

function Props.trolley(b, model, at, _o)
	local p = pen(b, model, at)
	for _, y in { 1, 2.8 } do
		p(3.4, 0.12, 2, 0, y, 0, STEEL, M.Metal)
	end
	for _, x in { -1.6, 1.6 } do
		for _, z in { -0.9, 0.9 } do
			p(0.12, 3, 0.12, x, 1.6, z, STEEL, M.Metal)
		end
	end
	p(0.8, 0.5, 0.6, -0.7, 3.1, 0, rgb(150, 156, 144), M.SmoothPlastic)
	can(p, 0.2, 0.8, 0.5, 2.86, 0.3, rgb(130, 96, 50), M.Glass)
	can(p, 0.16, 0.6, 1, 2.86, -0.2, rgb(120, 146, 130), M.Glass)
end

function Props.generator(b, model, at, _o)
	local p = pen(b, model, at)
	p(10, 1, 5, 0, 0.5, 0, DARK, M.Metal, SOLID)
	p(5.4, 4, 3.6, -1.8, 3, 0, rgb(120, 94, 36), M.Metal, SOLID)
	p(3.4, 3.4, 3.4, 2.9, 2.8, 0, rgb(70, 74, 72), M.Metal, { shape = "tube", solid = true })
	for i = 0, 5 do
		p(0.2, 3.4, 3.8, -4 + i * 0.85, 3, 0, rgb(92, 72, 28), M.Metal)
	end
	p(0.7, 4, 0.7, -3.2, 6.6, 0.8, RUST, M.CorrodedMetal)
	p(1.6, 1.6, 0.3, 2.9, 5.2, -1.4, rgb(50, 54, 52), M.Metal)
	p(0.3, 1.2, 0.3, 4.2, 5, -1.3, rgb(150, 40, 30), M.Metal, { r = { 30, 0, 0 }, name = "Lever" })
end

function Props.server(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	p(2.6, 7.6, 3, 0, 3.8, 0, rgb(34, 38, 40), M.Metal, SOLID)
	for i = 0, 8 do
		p(2.3, 0.6, 0.1, 0, 0.8 + i * 0.76, -1.54, rgb(52, 58, 60), M.Metal)
		for k = 0, 3 do
			if seed:NextNumber() < 0.45 then
				local lit = p(0.1, 0.1, 0.05, -0.9 + k * 0.24, 0.8 + i * 0.76, -1.62, if seed:NextNumber() < 0.7 then rgb(80, 220, 130) else rgb(255, 150, 40), M.Neon)
				lit.CastShadow = false
				lit.Name = "Blink"
			end
		end
	end
	if o.reels then
		for _, y in { 5.8, 3.6 } do
			p(0.1, 1.8, 1.8, 0, y, -1.62, rgb(140, 138, 128), M.Metal, { shape = "tube", r = { 0, 90, 0 } })
			p(0.12, 0.5, 0.5, 0, y, -1.64, DARK, M.SmoothPlastic, { shape = "tube", r = { 0, 90, 0 } })
		end
	end
end

function Props.console(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	local w = o.w or 8
	p(w, 2.8, 2.6, 0, 1.4, 0, rgb(66, 72, 70), M.Metal, SOLID)
	p(w, 0.2, 2, 0, 3.2, 0.2, rgb(90, 96, 90), M.Metal, { r = { -22, 0, 0 }, solid = true })
	p(w, 2.6, 0.8, 0, 4.4, 1.1, rgb(58, 62, 62), M.Metal, SOLID)
	for i = 0, math.floor(w * 1.6) do
		local x = -w / 2 + 0.5 + i * 0.6
		if x < w / 2 - 0.3 then
			can(p, 0.13, 0.2, x, 3.2 + seed:NextNumber(-0.05, 0.05), -0.2 + (i % 3) * 0.4, ({ DARK, PALE, rgb(140, 50, 40) })[i % 3 + 1], M.SmoothPlastic)
		end
	end
	for i = 0, math.floor(w / 2) - 1 do
		local x = -w / 2 + 1 + i * 2
		p(1.4, 1.1, 0.06, x, 4.9, 0.66, rgb(190, 180, 140), M.SmoothPlastic)
		p(0.05, 0.8, 0.04, x, 4.8, 0.62, rgb(140, 30, 24), M.SmoothPlastic, { r = { 0, 0, seed:NextNumber(-40, 40) }, name = "Needle" })
	end
end

function Props.reels(b, model, at, _o)
	local p = pen(b, model, at)
	p(3.4, 0.5, 2.6, 0, 0.25, 0, rgb(80, 72, 62), M.Metal)
	for _, x in { -0.85, 0.85 } do
		can(p, 0.72, 0.1, x, 0.6, 0.3, rgb(150, 148, 138), M.Metal, false, "Reel")
		can(p, 0.5, 0.14, x, 0.6, 0.3, rgb(54, 34, 26), M.SmoothPlastic)
	end
	p(0.8, 0.3, 0.4, 0, 0.6, -0.8, DARK, M.Metal)
	for i = 0, 3 do
		p(0.3, 0.12, 0.3, -0.7 + i * 0.4, 0.55, -1.1, PALE, M.SmoothPlastic)
	end
end

function Props.recorder(b, model, at, _o)
	local p = pen(b, model, at)
	p(1.2, 0.35, 0.8, 0, 0.18, 0, rgb(44, 44, 46), M.SmoothPlastic)
	p(0.7, 0.06, 0.4, -0.12, 0.38, 0.05, rgb(90, 96, 96), M.Glass)
	p(0.12, 0.08, 0.12, 0.46, 0.38, 0.1, rgb(220, 50, 40), M.Neon)
end

function Props.phone(b, model, at, _o)
	local p = pen(b, model, at)
	p(1.1, 0.4, 1, 0, 0.2, 0, rgb(30, 30, 32), M.SmoothPlastic, { r = { 8, 0, 0 } })
	p(1.4, 0.24, 0.3, 0, 0.55, 0.2, rgb(24, 24, 26), M.SmoothPlastic)
	can(p, 0.3, 0.05, 0, 0.42, -0.15, PALE, M.SmoothPlastic)
end

function Props.speaker(b, model, at, _o)
	local p = pen(b, model, at)
	p(1.6, 1.6, 0.6, 0, 0, 0.2, rgb(70, 60, 48), M.Wood)
	p(1.3, 1.3, 0.1, 0, 0, -0.14, rgb(34, 30, 28), M.Fabric)
end

function Props.photo(b, model, at, o)
	local p = pen(b, model, at)
	local w, h = o.w or 2, o.h or 1.5
	p(w + 0.3, h + 0.3, 0.12, 0, 0, 0, rgb(52, 38, 28), M.Wood)
	p(w, h, 0.05, 0, 0, -0.07, rgb(150, 138, 110), M.SmoothPlastic)
	-- Little grey people in rows.
	for i = 0, 6 do
		p(0.13, 0.32, 0.02, -w / 2 + 0.35 + i * (w - 0.7) / 6, -h * 0.1, -0.11, rgb(58, 54, 48), M.SmoothPlastic)
		p(0.02, 0.12, 0.12, -w / 2 + 0.35 + i * (w - 0.7) / 6, h * 0.08, -0.11, rgb(96, 86, 72), M.SmoothPlastic, { shape = "tube", r = { 0, 90, 0 } })
	end
end

function Props.plant(b, model, at, _o)
	local p = pen(b, model, at)
	can(p, 0.7, 1.3, 0, 0, 0, rgb(112, 66, 46), M.Slate, true)
	for i = 0, 8 do
		p(0.07, 2.4, 0.07, math.sin(i * 2.4) * 0.35, 2.2, math.cos(i * 2.4) * 0.35, rgb(78, 64, 38), M.Wood, { r = { math.cos(i * 2.4) * 22, 0, -math.sin(i * 2.4) * 22 } })
		p(0.4, 0.05, 0.9, math.sin(i * 2.4) * 0.95, 3.1 - (i % 3) * 0.4, math.cos(i * 2.4) * 0.95, rgb(92, 76, 42), M.LeafyGrass, { r = { 50, i * 137, 0 } })
	end
end

-- Forty-one pairs, side by side, toes to the wall.
function Props.shoes(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	for i = 0, (o.n or 6) - 1 do
		local tone = ({ rgb(30, 26, 24), rgb(78, 54, 38), rgb(120, 112, 100), rgb(54, 34, 34) })[seed:NextInteger(1, 4)]
		for _, s in { -0.2, 0.2 } do
			p(0.32, 0.26, 0.95, i * 1.1 + s, 0.13, 0, tone, M.Leather)
			p(0.32, 0.3, 0.45, i * 1.1 + s, 0.38, 0.24, tone, M.Leather)
		end
	end
end

function Props.coats(b, model, at, o)
	local p = pen(b, model, at)
	local n = o.n or 5
	p(n * 1.2, 0.3, 0.2, 0, 6, 0, WOOD, M.Wood)
	for i = 0, n - 1 do
		if i % 4 ~= 2 then
			local x = (i - (n - 1) / 2) * 1.2
			p(1, 3.4, 0.35, x, 4.2, -0.3, ({ rgb(170, 166, 150), rgb(58, 60, 58), rgb(92, 78, 58) })[i % 3 + 1], M.Fabric, { r = { 3, 0, 0 } })
			p(0.3, 2.6, 0.3, x - 0.6, 4.4, -0.3, ({ rgb(160, 156, 140), rgb(52, 54, 52), rgb(84, 70, 52) })[i % 3 + 1], M.Fabric, { r = { 0, 0, 5 } })
			p(0.3, 2.6, 0.3, x + 0.6, 4.4, -0.3, ({ rgb(160, 156, 140), rgb(52, 54, 52), rgb(84, 70, 52) })[i % 3 + 1], M.Fabric, { r = { 0, 0, -5 } })
		end
	end
end

function Props.board(b, model, at, o)
	local p = pen(b, model, at)
	local w, h = o.w or 7, o.h or 3.8
	p(w + 0.3, h + 0.3, 0.14, 0, 0, 0, rgb(70, 60, 48), M.Wood)
	b:text(model, at * new(0, 0, -0.1), w, h, o.words or "", { paper = rgb(34, 46, 42), color = rgb(206, 208, 196), size = o.size or 24, font = Enum.Font.IndieFlower })
end

function Props.monitors(b, model, at, _o)
	local p = pen(b, model, at)
	p(9, 7, 0.4, 0, 4.4, 1, rgb(48, 52, 50), M.Metal, SOLID)
	p(9.4, 0.25, 3, 0, 2.7, -0.4, rgb(80, 84, 78), M.Metal, SOLID)
	for _, x in { -4.4, 4.4 } do
		p(0.3, 2.7, 2.6, x, 1.35, -0.3, DARK, M.Metal, SOLID)
	end
	for i = 0, 5 do
		local x, y = -2.9 + (i % 3) * 2.9, 6.4 - (i // 3) * 2.2
		p(2.6, 1.9, 0.6, x, y, 0.6, rgb(96, 92, 80), M.SmoothPlastic)
		local screen = p(2.1, 1.5, 0.08, x, y, 0.28, rgb(30, 44, 42), M.Glass, { name = "Screen" })
		screen.CastShadow = false
		for k = 0, 4 do
			p(2, 0.03, 0.02, x, y - 0.6 + k * 0.3, 0.22, rgb(96, 150, 134), M.Neon, { t = 0.5 })
		end
	end
	for i = 0, 6 do
		can(p, 0.12, 0.1, -3 + i, 2.85, -1, if i % 2 == 0 then rgb(160, 50, 40) else PALE, M.SmoothPlastic)
	end
end

function Props.lift(b, model, at, _o)
	-- A cage you ride in: back, sides and a floor plate.
	local p = pen(b, model, at)
	p(8, 0.2, 8, 0, 0.1, 0, rgb(72, 74, 72), M.DiamondPlate)
	for _, x in { -4, 4 } do
		for k = -3, 3 do
			p(0.14, 9, 0.14, x, 4.5, k * 1.3, STEEL, M.Metal)
		end
		p(0.2, 0.3, 8, x, 3.4, 0, rgb(170, 130, 40), M.Metal, SOLID)
	end
	for k = -3, 3 do
		p(0.14, 9, 0.14, k * 1.3, 4.5, 4, STEEL, M.Metal)
	end
	p(0.9, 1.5, 0.4, 3.7, 4, -2.6, rgb(60, 64, 62), M.Metal)
	p(0.4, 0.4, 0.2, 3.45, 4.2, -2.6, rgb(180, 50, 40), M.Neon)
end

function Props.stairs(b, model, at, o)
	-- Down and away from you, into the dark.
	local p = pen(b, model, at)
	for i = 0, (o.n or 9) - 1 do
		p(o.w or 7, 0.8, 1.3, 0, -0.4 - i * 0.8, -i * 1.2, rgb(88, 88, 82), M.Concrete)
		p(o.w or 7, 0.1, 0.2, 0, 0.02 - i * 0.8, -i * 1.2 + 0.55, rgb(160, 126, 40), M.DiamondPlate)
	end
end

function Props.tree(b, model, at, o)
	local p = pen(b, model, at)
	local h = o.h or 26
	can(p, 0.55, h * 0.9, 0, -0.5, 0, rgb(40, 34, 30), M.Wood)
	local seed = seedOf(at)
	for i = 0, 8 do
		local y = h * (0.24 + i * 0.085)
		local r = (1 - i / 10) * h * 0.2
		for k = 0, 4 do
			local a = k * 72 + i * 31 + seed:NextNumber(-12, 12)
			p(0.7, 0.5, r, math.sin(math.rad(a)) * r / 2, y - r * 0.16, math.cos(math.rad(a)) * r / 2, rgb(22, 30, 26):Lerp(rgb(34, 42, 34), seed:NextNumber()), M.LeafyGrass, { r = { 18, a, 0 } })
		end
	end
end

function Props.van(b, model, at, _o)
	local p = pen(b, model, at)
	local body, glass = rgb(94, 104, 102), rgb(26, 32, 34)
	p(6.4, 4.4, 11, 0, 3.7, 1.4, body, M.Metal, SOLID)
	p(6.4, 2, 3.4, 0, 2.5, -5.6, body, M.Metal, SOLID)
	p(6.2, 2.2, 2.4, 0, 4.7, -4.6, body, M.Metal, { r = { 26, 0, 0 } })
	p(5.6, 2, 0.1, 0, 4.9, -5.5, glass, M.Glass, { r = { 32, 0, 0 } })
	p(6.5, 0.4, 14, 0, 2.4, -0.2, rgb(150, 92, 40), M.Metal)
	for _, x in { -3.25, 3.25 } do
		p(0.06, 1.7, 2.6, x, 4.8, -2.6, glass, M.Glass)
		for _, z in { -5, 4.4 } do
			p(0.9, 2.2, 2.2, x * 0.9, 1.1, z, rgb(18, 18, 18), M.Rubber, { shape = "tube" })
			p(0.94, 1, 1, x * 0.9, 1.1, z, STEEL, M.Metal, { shape = "tube" })
		end
	end
	for _, x in { -2.3, 2.3 } do
		p(0.9, 0.6, 0.1, x, 2.7, -7.33, rgb(255, 226, 170), M.Neon, { name = "Headlamp" })
		p(0.5, 0.8, 0.1, x, 3, 6.95, rgb(150, 24, 18), M.SmoothPlastic)
	end
	p(5, 0.5, 0.3, 0, 1.6, -7.4, DARK, M.Metal)
end

function Props.campfire(b, model, at, _o)
	local p = pen(b, model, at)
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2
		p(0.9, 0.7, 0.8, math.cos(a) * 1.7, 0.3, math.sin(a) * 1.7, rgb(82, 80, 76), M.Slate, { r = { 0, i * 50, 12 } })
	end
	for i = 0, 3 do
		p(2.4, 0.35, 0.35, 0, 0.5 + i * 0.1, 0, rgb(46, 32, 24), M.Wood, { r = { 0, i * 48, 14 } })
	end
	local glow = p(1, 0.6, 1, 0, 0.6, 0, rgb(255, 130, 50), M.Neon, { shape = "ball", name = "Fire" })
	glow.CastShadow = false
	-- The light sits up in the flames, clear of the stones, or they'd keep it all to themselves.
	local flame = p(0.2, 0.2, 0.2, 0, 2.8, 0, rgb(255, 130, 50), M.Neon, { t = 1, name = "Flame" })
	flame.Parent = glow
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 150, 76)
	light.Range = 46
	light.Brightness = 3.4
	light.Shadows = true
	light.Parent = flame
	CollectionService:AddTag(glow, "Fire")
end

function Props.sleepingbag(b, model, at, o)
	local p = pen(b, model, at)
	p(2.2, 0.35, 5.6, 0, 0.18, 0, o.color or rgb(60, 80, 90), M.Fabric)
	p(1.9, 0.4, 1.1, 0, 0.4, 2.1, rgb(150, 144, 126), M.Fabric)
end

function Props.mug(b, model, at, _o)
	local p = pen(b, model, at)
	can(p, 0.22, 0.45, 0, 0, 0, rgb(170, 164, 146), M.SmoothPlastic)
end

function Props.gate(b, model, at, o)
	local p = pen(b, model, at)
	for _, s in { -1, 1 } do
		p(1.4, 12, 1.4, s * 9.4, 6, 0, rgb(80, 82, 78), M.Concrete, SOLID)
		for i = 0, 8 do
			p(0.2, 8, 0.2, s * (0.6 + i), 4.4, 0, rgb(66, 70, 68), M.Metal)
		end
		for _, y in { 0.8, 4.4, 8 } do
			p(8.6, 0.24, 0.3, s * 4.5, y, 0, rgb(66, 70, 68), M.Metal)
		end
	end
	p(18, 1.8, 0.3, 0, 11, 0, rgb(46, 56, 54), M.Metal)
	b:text(model, at * new(0, 11, -0.2), 17, 1.7, o.words or "BLACKWATER STATION", { color = rgb(190, 182, 156), size = 52, reach = 240 })
end

function Props.booth(b, model, at, _o)
	local p = pen(b, model, at)
	local wall = rgb(108, 106, 92)
	p(9, 0.4, 9, 0, 0.2, 0, rgb(70, 70, 66), M.Concrete, SOLID)
	p(9.8, 0.5, 9.8, 0, 9, 0, rgb(52, 56, 54), M.Metal)
	for _, x in { -4.3, 4.3 } do
		p(0.4, 3.4, 9, x, 1.9, 0, wall, M.Concrete, SOLID)
		p(0.4, 1, 9, x, 8.4, 0, wall, M.Concrete)
		p(0.14, 4.4, 8.6, x, 5.7, 0, rgb(140, 160, 156), M.Glass, { t = 0.75, solid = true }).CanQuery = false
	end
	p(9, 8.6, 0.4, 0, 4.6, 4.3, wall, M.Concrete, SOLID)
	for _, x in { -3.3, 3.3 } do
		p(2.4, 8.6, 0.4, x, 4.6, -4.3, wall, M.Concrete, SOLID)
	end
	p(6, 0.2, 2, 0, 3.4, 3, WOOD, M.Wood, SOLID)
	p(1.6, 0.1, 1.2, -1.4, 3.56, 3, PAPER, M.SmoothPlastic)
	p(1.2, 0.9, 0.8, 1.6, 3.95, 3.2, rgb(70, 64, 54), M.SmoothPlastic)
end

function Props.antenna(b, model, at, o)
	local p = pen(b, model, at)
	local h = o.h or 22
	for i = 0, 2 do
		local a = i * 2.094
		p(0.35, h, 0.35, math.cos(a) * 2, h / 2, math.sin(a) * 2, rgb(120, 60, 44), M.CorrodedMetal, SOLID)
	end
	for k = 1, h - 1, 3 do
		for i = 0, 2 do
			local a = i * 2.094 + 1.047
			p(0.16, 0.16, 3.5, math.cos(a) * 1, k, math.sin(a) * 1, STEEL, M.Metal, { r = { 0, -math.deg(a), 0 } })
		end
	end
	for k = 6, h - 2, 5 do
		p(9, 0.2, 0.2, 0, k, 0, STEEL, M.Metal, { r = { 0, k * 23, 0 } })
	end
end

function Props.crt(b, model, at, o)
	crt(b, model, at, o.s or 2, o.words)
end

-- One of the people it kept: stood where it remembers them. It never saw a face, only
-- heard them, so there are hollows where a face would be and nothing in them.
function Props.kept(b, model, at, o)
	local p = pen(b, model, at)
	local seed = seedOf(at)
	local coat = o.coat or ({ rgb(150, 146, 134), rgb(58, 62, 68), rgb(96, 80, 62), rgb(62, 76, 70) })[seed:NextInteger(1, 4)]
	local skin = rgb(146, 132, 118)
	local hair = ({ rgb(38, 29, 24), rgb(72, 62, 50), rgb(24, 22, 22) })[seed:NextInteger(1, 3)]
	local lean, long = seed:NextNumber(-3, 3), seed:NextInteger(1, 2) == 1
	local egg = { shape = "egg" }
	for _, s in { -1, 1 } do
		p(0.66, 2.9, 0.74, s * 0.36, 1.5, 0, rgb(34, 36, 42), M.Fabric, egg)
		p(0.46, 0.34, 0.95, s * 0.38, 0.17, -0.14, rgb(22, 20, 20), M.SmoothPlastic, egg)
		p(0.56, 1.7, 0.6, s * 0.98, 4.15, 0.03, coat, M.Fabric, { shape = "egg", r = { 0, 0, s * 7 } })
		p(0.46, 1.6, 0.5, s * 1.1, 3, -0.06, coat, M.Fabric, { shape = "egg", r = { 7, 0, s * 2 } })
		p(0.3, 0.62, 0.36, s * 1.12, 2.12, -0.14, skin, M.SmoothPlastic, egg)
	end
	-- Coat: chest, waist, and the length of it.
	p(1.9, 1.9, 1.08, 0, 4.15, 0, coat, M.Fabric, egg)
	p(1.95, 0.8, 0.86, 0, 4.72, 0.02, coat, M.Fabric, egg)
	p(1.5, 2.6, 0.96, 0, 3.2, 0, coat, M.Fabric, egg)
	p(1.56, 2.5, 1, 0, 2.35, 0, coat, M.Fabric, egg)
	p(0.24, 0.9, 0.1, 0, 4.55, -0.46, rgb(196, 190, 174), M.Fabric)
	p(0.42, 0.9, 0.44, 0, 5.2, 0.02, skin, M.SmoothPlastic, egg)
	local head = at * new(0, 5.35, 0) * angles(math.rad(-(o.nod or 14)), 0, math.rad(lean))
	local q = pen(b, model, head)
	q(0.86, 1.16, 0.96, 0, 0.55, -0.02, skin, M.SmoothPlastic, egg)
	q(0.6, 0.56, 0.6, 0, 0.2, -0.12, skin, M.SmoothPlastic, egg)
	for _, s in { -1, 1 } do
		q(0.24, 0.2, 0.1, s * 0.18, 0.62, -0.425, rgb(84, 70, 61), M.SmoothPlastic, egg)
	end
	q(0.94, 0.92, 0.94, 0, 0.78, 0.1, hair, M.Fabric, egg)
	if long then
		q(0.84, 1.2, 0.5, 0, 0.35, 0.3, hair, M.Fabric, egg)
	end
end

return Props
