--!nonstrict
-- Environmental destruction: panels, windows, floors that pancake when their walls go,
-- fuel tanks that cook off, felled trees and shell craters. Debris itself is simulated
-- on clients; the server only decides what broke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local World = require(Shared.World.World)
local Builder = require(script.Parent.MapBuilder)
local D = {}

D.felled = {} -- [tree id] = true
local broken = {}
local felledQueue = {}
local chunkCache = {}
local craters = 0
D.onFuel = nil

function D.reset()
	table.clear(D.felled)
	table.clear(broken)
	table.clear(felledQueue)
	table.clear(chunkCache)
	craters = 0
end

local function queueDebris(part, force)
	if #broken < 90 then
		local c = part.Color
		table.insert(broken, { part.CFrame, part.Size, Color3.new(c.R, c.G, c.B), part.Material.Name, force })
	end
end

local function remove(part, info, force)
	Builder.parts[part] = nil
	local b = info.building
	local fl = b.floors[info.floor]
	fl.parts[part] = nil
	queueDebris(part, force)
	part:Destroy()
	if info.kind == "wall" then
		fl.alive -= 1
	end
	if info.kind == "fuel" and D.onFuel then
		task.delay(0.12, D.onFuel, part.Position)
	end
end

function D.collapse(b, from: number)
	if b.fallen and b.fallen <= from then
		return
	end
	b.fallen = from
	Net.Event:FireAllClients("Collapse", b.position, b.count, b.name)
	task.spawn(function()
		for f = from, b.count do
			local fl = b.floors[f]
			local n = 0
			for part in table.clone(fl.parts) do
				local info = Builder.parts[part]
				if info and info.kind ~= "solid" then
					n += 1
					remove(part, info, Vector3.new(math.random(-6, 6), -8, math.random(-6, 6)))
				end
			end
			if n > 0 then
				task.wait(0.09)
			end
		end
	end)
end

function D.hit(part, damage: number, force: Vector3?): boolean
	local info = Builder.parts[part]
	if not info or info.kind == "solid" then
		return false
	end
	info.hp -= damage
	if info.hp > 0 then
		return false
	end
	remove(part, info, force or Vector3.zero)
	local b = info.building
	local fl = b.floors[info.floor]
	if fl.total > 0 and fl.alive / fl.total < 0.46 then
		D.collapse(b, info.floor)
	end
	return true
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.MaxParts = 260

function D.blast(pos: Vector3, radius: number, power: number)
	local map = workspace:FindFirstChild("Map")
	if map then
		overlap.FilterDescendantsInstances = { map }
		for _, part in workspace:GetPartBoundsInRadius(pos, radius, overlap) do
			local closest = part.CFrame:PointToObjectSpace(pos)
			local h = part.Size / 2
			local q = Vector3.new(math.clamp(closest.X, -h.X, h.X), math.clamp(closest.Y, -h.Y, h.Y), math.clamp(closest.Z, -h.Z, h.Z))
			local dist = (closest - q).Magnitude
			local f = 1 - math.clamp(dist / radius, 0, 1)
			if f > 0 then
				local dir = part.Position - pos
				D.hit(part, power * f * 1.6, if dir.Magnitude > 0.1 then dir.Unit * (18 + power * f * 0.06) else Vector3.new(0, 20, 0))
			end
		end
	end
	D.fell(pos, radius * 0.8)
	-- craters: only real terrain, bounded so long matches stay cheap
	if radius >= 14 and craters < 260 and Builder.world then
		local ground = Builder.world:height(pos.X, pos.Z)
		if pos.Y - ground < radius * 0.4 and ground > Builder.world.sea + 2 then
			local _, pad = Builder.world:height(pos.X, pos.Z)
			if pad < 0.98 then -- runways and bases keep their foundations
				craters += 1
				local r = math.min(radius * 0.32, 17)
				workspace.Terrain:FillBall(Vector3.new(pos.X, ground + r * 0.45, pos.Z), r, Enum.Material.Air)
			end
		end
	end
end

local function trees(cx, cz)
	local key = cx * 4096 + cz
	local t = chunkCache[key]
	if not t then
		t = Builder.world:scatter(cx, cz)
		chunkCache[key] = t
	end
	return t
end

-- knocks down trees near a point; returns how many fell (vehicles lose speed)
function D.fell(pos: Vector3, radius: number, dir: Vector3?): number
	if not Builder.world then
		return 0
	end
	local count = 0
	local C = World.CHUNK
	for cx = math.floor((pos.X - radius) / C), math.floor((pos.X + radius) / C) do
		for cz = math.floor((pos.Z - radius) / C), math.floor((pos.Z + radius) / C) do
			for _, t in trees(cx, cz) do
				if t.kind ~= "rock" and not D.felled[t.id] and pos.Y - t.y < 30 * t.s and pos.Y > t.y - 12 then
					local dx, dz = t.x - pos.X, t.z - pos.Z
					if dx * dx + dz * dz < radius * radius then
						D.felled[t.id] = true
						count += 1
						local d = dir or Vector3.new(dx, 0, dz)
						table.insert(felledQueue, { t.id, math.floor(math.deg(math.atan2(d.X, d.Z))) })
					end
				end
			end
		end
	end
	return count
end

-- once per heartbeat batch
function D.flush()
	if #broken > 0 then
		Net.Shots:FireAllClients("Debris", table.move(broken, 1, math.min(#broken, 9), 1, {}))
		if #broken > 9 then
			broken = table.move(broken, 10, #broken, 1, {})
		else
			broken = {}
		end
	end
	if #felledQueue > 0 then
		Net.Event:FireAllClients("Fell", felledQueue)
		felledQueue = {}
	end
end

function D.snapshot()
	local out = {}
	for id in D.felled do
		table.insert(out, id)
	end
	return out
end

return D
