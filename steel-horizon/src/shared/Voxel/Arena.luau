--!nonstrict
-- A block map as the rest of the game sees a theatre: the same questions (height, bases, sea) and the
-- same kind of layout, plus the blocks themselves in .grid. Server and clients draw the same one.
local Blocks = require(script.Parent.Blocks)
local Settings = require(script.Parent.Settings)
local MapKit = require(script.Parent.MapKit)
local Grid = require(script.Parent.Grid)
local Style = require(script.Parent.Parent.Style)
local C = Settings.CELL
local A = {}
A.__index = A

function A.new(id: string, def)
	local map = require(script.Parent.Maps[def.voxel])(MapKit)
	local g = map.grid
	local self = setmetatable({ id = id, def = def, voxel = true, map = map, grid = g, sea = def.sea, pads = {}, roads = {}, half = math.max(g.sx, g.sz) * C / 2 + 6 }, A)
	self.top = table.create(g.sx * g.sz, 0)
	for z = 0, g.sz - 1 do
		for x = 0, g.sx - 1 do
			-- the ground outdoors or on the lowest floor: the first place with room for a man above
			local y = 1
			while y < g.sy - 1 and (g:solid(x, y, z) or g:solid(x, y + 1, z)) do
				y += 1
			end
			self.top[x + g.sx * z + 1] = y
		end
	end
	def.bases = {}
	for _, team in { "Volk", "Sokol" } do
		local s = self:place(map.flags[team])
		table.insert(def.bases, { team = team, x = s.X, z = s.Z, y = s.Y, dir = if team == "Volk" then 1 else -1 })
	end
	return self
end
function A:place(p): Vector3
	return self.grid:foot(p[1], p[2], p[3])
end
function A:height(x: number, z: number): (number, number)
	local g = self.grid
	local q = (Vector3.new(x, 0, z) - g.at) / C
	local i, j = math.floor(q.X), math.floor(q.Z)
	if i < 0 or j < 0 or i >= g.sx or j >= g.sz then
		return g.at.Y + 3 * C, 1
	end
	return g.at.Y + self.top[i + g.sx * j + 1] * C, 1
end
function A:ground(x, z)
	return self:height(x, z)
end
function A:cut(_, _, h)
	return h, 0
end
function A:material()
	return "Grass"
end
function A:scatter()
	return {}
end
-- the colour seen from above, for the map
function A:paint(x: number, z: number): (Color3, number)
	local g = self.grid
	local q = (Vector3.new(x, 0, z) - g.at) / C
	local i, j = math.floor(q.X), math.floor(q.Z)
	if i < 0 or j < 0 or i >= g.sx or j >= g.sz then
		return Color3.fromRGB(46, 52, 66), 0
	end
	for y = g.sy - 1, 0, -1 do
		local k = g:get(i, y, j)
		if k ~= 0 and k ~= Blocks.Glass then
			return Blocks.LIST[k].Colors[Grid.shade(k, i, y, j)], y
		end
	end
	return Color3.new(), 0
end

function A:layout()
	local map = self.map
	local out = { structures = {}, zones = {}, spawns = {} }
	for _, team in { "Volk", "Sokol" } do
		local list = {}
		for _, p in map.spawns[team] do
			table.insert(list, CFrame.new(self:place(p)) * CFrame.Angles(0, if team == "Volk" then 0 else math.pi, 0))
		end
		out.spawns[team] = { jet = {}, heli = {}, ground = {}, infantry = list, boat = {}, deck = {}, bay = {} }
	end
	out.free = {}
	for _, p in map.free do
		local at = self:place(p)
		table.insert(out.free, CFrame.lookAt(at, Vector3.new(0, at.Y, 0)))
	end
	for _, id in { "A", "B", "C", "D", "E" } do
		table.insert(out.zones, { id = id, name = map.names[id] or id, cf = CFrame.new(self:place(map.zones[id])), radius = if id == "C" then 17 else 14 })
	end
	out.flags = { Volk = self:place(map.flags.Volk), Sokol = self:place(map.flags.Sokol) }
	return out
end

-- Big simple shapes round the arena, so that it does not float in nothing: { size, cframe, colour }
function A:around()
	local kind = self.map.info.around
	local out = {}
	local function box(x, y, z, sx, sy, sz, r, g, b, yaw)
		table.insert(out, { size = Vector3.new(sx, sy, sz), cf = CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, yaw or 0, 0), color = Color3.fromRGB(r, g, b) })
	end
	local function R(i, n)
		return Grid.hash(i, n, 77) % 1000 / 1000
	end
	local g0 = 3 * C - 0.2
	local HX, HZ = self.grid.sx * C / 2, self.grid.sz * C / 2
	local tone = Blocks.LIST[self.map.info.ground].Colors[1]
	local r, g, b = tone.R * 255, tone.G * 255, tone.B * 255
	if kind == "sea" then
		g0 = 2.7 * C
	end
	-- the land goes on, a little lower than the arena
	for _, s in { -1, 1 } do
		box(s * (HX + 450), g0 - 9.4, 0, 900, 9, 2 * HZ, r, g, b)
		box(0, g0 - 9.4, s * (HZ + 450), 2 * HX + 1800, 9, 900, r, g, b)
	end
	for i = 1, 44 do
		local a = i / 44 * math.pi * 2 + R(i, 1) * 0.1
		local far = 1 + R(i, 2) * (if kind == "sea" then 1.9 else 1.1)
		local x, z = math.cos(a) * (HX + 60) * far * 1.15, math.sin(a) * (HZ + 50) * far * 1.15
		if math.abs(x) < HX + 34 and math.abs(z) < HZ + 34 then
			x = (if x < 0 then -1 else 1) * (HX + 40 + R(i, 3) * 60)
		end
		local w, d = 24 + R(i, 4) * 30, 24 + R(i, 5) * 30
		if kind == "city" then
			local h = 40 + R(i, 6) ^ 2 * 190
			local t = ({ { 246, 226, 188 }, { 204, 98, 76 }, { 86, 188, 184 }, { 150, 122, 214 }, { 168, 176, 190 } })[i % 5 + 1]
			box(x, g0, z, w, h, d, t[1], t[2], t[3])
			box(x, g0 + h, z, w + 3, 4, d + 3, t[1] * 0.72, t[2] * 0.72, t[3] * 0.72)
			for f = 14, h - 10, 16 do
				box(x, g0 + f, z, w + 0.8, 6, d + 0.8, 84, 130, 176)
			end
		elseif kind == "dunes" or kind == "ice" then
			local h = 16 + R(i, 6) * 60
			local t = if kind == "ice" then { 232, 241, 252 } else { 232, 202, 136 }
			for s = 0, 3 do
				local f = 1 - s * 0.23
				local q = 1 - s * 0.045
				box(x, g0 + h * s / 4, z, w * 2.2 * f, h / 4, d * 2.2 * f, t[1] * q, t[2] * q, t[3] * q)
			end
		elseif kind == "works" then
			local h = 20 + R(i, 6) * 60
			if i % 3 == 0 then
				box(x, g0, z, 12, h + 70, 12, 188, 84, 66)
				box(x, g0 + h + 58, z, 13, 6, 13, 246, 226, 188)
			else
				local t = ({ { 142, 156, 178 }, { 196, 112, 62 }, { 76, 84, 104 } })[i % 3 + 1]
				box(x, g0, z, w * 1.5, h, d * 1.5, t[1], t[2], t[3])
				box(x, g0 + h, z, w * 1.5 + 2, 4, d * 1.5 + 2, 255, 204, 48)
			end
		elseif i % 4 == 0 then -- islands far out
			local h = 14 + R(i, 6) * 26
			box(x * 1.3, g0 - 1, z * 1.3, w * 2, 5, d * 2, 240, 212, 148)
			box(x * 1.3, g0 + 4, z * 1.3, w * 1.5, h * 0.5, d * 1.5, 98, 174, 74)
			box(x * 1.3, g0 + 4 + h * 0.5, z * 1.3, w, h * 0.5, d, 108, 186, 82)
		end
	end
	return out
end
A.Style = Style
return A
