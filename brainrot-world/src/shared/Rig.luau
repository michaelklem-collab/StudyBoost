--!nonstrict
-- A creature that can move: the parts of one recipe, posed from the clock. No Motor6Ds, no
-- animation uploads; the same code runs in the world and inside the little preview windows.
local Builder = require(script.Parent.Builder)
local Creatures = require(script.Parent.Creatures)
local R = {}
R.__index = R
local sin, pi, rad = math.sin, math.pi, math.rad
local ID = CFrame.identity
local AXIS = { x = Vector3.xAxis, y = Vector3.yAxis, z = Vector3.zAxis }

function R.new(id: string, parent: Instance, scale: number?, skin, lite: boolean?)
	local recipe = Creatures.recipe(id, lite)
	local k = scale or 1
	local self = setmetatable({ id = id, recipe = recipe, scale = k, parts = Builder.parts(recipe, parent, k, skin), offsets = {}, groups = {}, cfs = {}, special = nil, phase = 0 }, R)
	local index = {}
	for i, q in recipe.parts do
		local g = index[q.group]
		if not g then
			local pivot = recipe.pivots[q.group] or Vector3.zero
			g = { name = q.group, pivot = CFrame.new(pivot * k), back = CFrame.new(-pivot * k), idle = recipe.idle[q.group], act = recipe.special[q.group], paw = string.match(q.group, "^foot") ~= nil or string.match(q.group, "^leg%u") ~= nil, cf = ID }
			index[q.group] = g
			table.insert(self.groups, g)
		end
		self.offsets[i] = { g, CFrame.new(q.cf.Position * k) * q.cf.Rotation }
	end
	self.height = recipe.tall * k -- with hat
	return self
end

function R:act() -- plays the special move once
	self.special = 0
end

local function idle(e, t: number)
	if e.spin then
		return CFrame.fromAxisAngle(AXIS[e.axis or "y"], rad(e.spin * t) % (2 * pi))
	end
	return CFrame.fromAxisAngle(AXIS[e[1]], rad(e[2]) * sin(t * e[3] + (e[4] or 0)))
end
local function act(e, p: number)
	local up = if e.beats then sin(p * pi * e.beats) else sin(p * pi)
	local cf = ID
	if e.move then
		cf = CFrame.new(e.move[1] * up, e.move[2] * (if e.beats then math.abs(up) else up), e.move[3] * up)
	end
	local r = e.turn
	if r then
		local function a(d)
			-- whole turns go round once; anything else goes there and back
			return if math.abs(d) >= 360 and not e.beats then rad(d) * p * p * (3 - 2 * p) else rad(d) * up
		end
		cf *= CFrame.Angles(a(r[1]), a(r[2]), a(r[3]))
	end
	return cf
end

-- cf: where the feet are. t: seconds. dt moves the special along. hop: 0..1, the walking hop
function R:pose(cf: CFrame, t: number, dt: number?, hop: number?)
	local recipe, k = self.recipe, self.scale
	t += self.phase
	if self.special then
		self.special += (dt or 0) / recipe.special.time
		if self.special >= 1 then
			self.special = nil
		end
	end
	local p = self.special
	local all = cf
	if hop then
		all *= CFrame.new(0, math.abs(sin(hop * pi)) * 1.1 * k, 0) * CFrame.Angles(0, 0, sin(hop * 2 * pi) * 0.09)
	end
	if p and recipe.special.body then
		local c = CFrame.new(0, self.height * 0.45, 0)
		local e = act(recipe.special.body, p)
		all *= c * CFrame.new(e.Position * k) * e.Rotation * c:Inverse()
	end
	local bob = recipe.idle.bob
	local soft = all * CFrame.new(0, (sin(t * bob[2]) * 0.5 + 0.5) * bob[1] * k, 0)
	if recipe.idle.body then
		soft *= idle(recipe.idle.body, t)
	end
	for _, g in self.groups do
		local base = if g.paw then all else soft
		if g.name ~= "body" and (g.idle or (p and g.act)) then
			base *= g.pivot
			if g.idle then
				base *= idle(g.idle, t)
			end
			if p and g.act then
				local e = act(g.act, p)
				base *= CFrame.new(e.Position * k) * e.Rotation
			end
			base *= g.back
		end
		g.cf = base
	end
	for i, q in self.offsets do
		self.cfs[i] = q[1].cf * q[2]
	end
	return self.cfs
end

-- moves the parts one by one, for preview windows
function R:show(cf: CFrame, t: number, dt: number?)
	for i, c in self:pose(cf, t, dt) do
		self.parts[i].CFrame = c
	end
end

return R
