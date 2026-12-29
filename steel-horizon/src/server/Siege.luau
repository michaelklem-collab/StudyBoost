--!nonstrict
-- Spawn Siege: three generators behind each side's front. Everything that does damage hurts the
-- enemy's; the owner's hammer mends them. The state is shown under ReplicatedStorage.Match.Cores.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Weapons = require(script.Parent.WeaponService)
local G = {}
G.HP = 3500
G.cores = {} -- {team, index, hp, part, node, ...}
G.onDestroyed = nil :: any -- (core, killer)
local model
local nodes

function G.clear()
	for _, c in G.cores do
		Weapons.forget(c)
	end
	table.clear(G.cores)
	if model then
		model:Destroy()
		model = nil
	end
	if nodes then
		nodes:Destroy()
		nodes = nil
	end
end

local function share(side): number
	local sum = 0
	for _, c in G.cores do
		sum += if c.team == side then math.max(c.hp, 0) else 0
	end
	return sum / (G.HP * 3) * 100
end
G.share = share

local function build(at: Vector3, side: string, index: number)
	local m = Instance.new("Model")
	m.Name = "Generator"
	local team = Config.TEAMS[side].color
	local parts = {}
	local function part(size, off, color, material, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size, p.CFrame, p.Color, p.Material = size, CFrame.new(at) * off, color, material
		if shape then
			p.Shape = shape
		end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CollisionGroup = "World"
		p.Parent = m
		table.insert(parts, p)
		return p
	end
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local steel, dark = Color3.fromRGB(150, 158, 170), Color3.fromRGB(62, 66, 76)
	part(Vector3.new(16, 2, 16), CFrame.new(0, 0.4, 0), dark, Enum.Material.SmoothPlastic)
	part(Vector3.new(13, 1.4, 13), CFrame.new(0, 2, 0), Color3.fromRGB(240, 184, 40), Enum.Material.SmoothPlastic)
	local core = part(Vector3.new(11, 7.4, 7.4), CFrame.new(0, 8, 0) * up, team, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	for i = 0, 3 do
		local y = 4.4 + i * 2.6
		part(Vector3.new(0.9, 9, 9), CFrame.new(0, y, 0) * up, steel, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		part(Vector3.new(1.6, 13, 1.6), CFrame.new(math.cos(a) * 7.2, 6.4, math.sin(a) * 7.2), dark, Enum.Material.SmoothPlastic)
	end
	part(Vector3.new(12.4, 1.4, 12.4), CFrame.new(0, 13.4, 0), dark, Enum.Material.SmoothPlastic)
	local lamp = part(Vector3.new(2.6, 5, 5), CFrame.new(0, 15.2, 0) * up, team, Enum.Material.Neon, Enum.PartType.Cylinder)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = team, 46, 2
	light.Parent = lamp
	m.Parent = model
	local node = Instance.new("Configuration")
	node.Name = side .. index
	node:SetAttribute("Side", side)
	node:SetAttribute("Index", index)
	node:SetAttribute("Position", at + Vector3.new(0, 8, 0))
	node:SetAttribute("Health", 1)
	node.Parent = nodes
	local c = { team = side, index = index, hp = G.HP, part = core, reach = 7, dead = false, node = node, lamp = lamp, light = light, model = m, at = at }
	function c:hit(damage: number, killer, pos, w)
		if self.dead then
			return 0
		end
		if w and (w.pen or 0) < 15 and (w.blast or 0) < 5 then
			damage *= 0.35 -- small arms only scratch it
		end
		self.hp -= damage
		self.node:SetAttribute("Health", math.max(0, math.ceil(self.hp / G.HP * 100) / 100))
		local t = os.clock()
		if t - (self.alarm or -30) > 14 then
			self.alarm = t
			Net.Event:FireAllClients("Radio", "core_attack", self.team, tostring(self.index))
		end
		if self.hp <= 0 then
			self.dead = true
			self.lamp.Material, self.lamp.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(40, 40, 44)
			self.light.Enabled = false
			for _, p in self.parts do
				p.Color = p.Color:Lerp(Color3.fromRGB(34, 30, 30), 0.82)
			end
			Net.Event:FireAllClients("Explosion", self.part.Position, 44, "ground", "fuel")
			Net.Event:FireAllClients("Radio", "core_lost", self.team, tostring(self.index))
			if G.onDestroyed then
				G.onDestroyed(self, killer)
			end
		end
		return damage
	end
	-- the owner's hammer
	function c:mend(amount: number)
		if not self.dead then
			self.hp = math.min(G.HP, self.hp + amount)
			self.node:SetAttribute("Health", math.ceil(self.hp / G.HP * 100) / 100)
		end
	end
	Weapons.thing(c, parts)
	table.insert(G.cores, c)
end

-- places: [side] = three positions on the ground
function G.start(folder, places)
	G.clear()
	model = Instance.new("Model")
	model.Name = "Generators"
	model.Parent = workspace
	nodes = Instance.new("Folder")
	nodes.Name = "Cores"
	nodes.Parent = folder
	for side, list in places do
		for i, at in list do
			build(at, side, i)
		end
	end
end

-- the nearest generator of the other side that still runs
function G.target(side: string, from: Vector3)
	local best, dist
	for _, c in G.cores do
		if c.team ~= side and not c.dead then
			local d = (c.at - from).Magnitude
			if not dist or d < dist then
				best, dist = c, d
			end
		end
	end
	return best, dist
end

return G
