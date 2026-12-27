--!strict
-- Plans a rift from a seed. Every world uses the same planner and dresses it differently. Only numbers come out: the server's
-- MapBuilder turns them into parts. All positions are relative to the rift centre and
-- every `pos.Y` is the walkable top.
--
-- Rules the generator keeps, which the tests check on hundreds of seeds:
--   * islets never overlap, and bridges never cut through an islet
--   * every islet can be reached from the hub and has a way back

export type Islet = { id: number, kind: string, pos: Vector3, radius: number, parent: number? }
export type Bridge = { a: Vector3, b: Vector3, from: number, to: number }
export type Pad = { from: Vector3, to: Vector3, islet: number, target: number, hidden: boolean }
export type Prop = { kind: string, pos: Vector3, scale: number, yaw: number, islet: number }
export type Loot = { kind: string, pos: Vector3 }
export type Layout = {
	islets: { Islet },
	bridges: { Bridge },
	pads: { Pad },
	props: { Prop },
	loot: { Loot },
	chests: { { pos: Vector3, islet: number, kind: string } },
	drums: { Vector3 },
	temple: number?,
	secret: number?,
	spawn: Vector3,
	gate: Vector3,
	friend: Vector3, -- where the tutorial's first creature waits
	gates: { Vector3 }, -- where the exit can move to
}

local MapLayout = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Shortest flat distance from a point to a line segment.
local function toSegment(p: Vector3, a: Vector3, b: Vector3): number
	local fp, fa, fb = flat(p), flat(a), flat(b)
	local along = fb - fa
	local t = math.clamp((fp - fa):Dot(along) / math.max(along:Dot(along), 0.001), 0, 1)
	return (fp - (fa + along * t)).Magnitude
end

function MapLayout.generate(seed: number, tutorial: boolean?): Layout
	local rng = Random.new(seed)
	local layout: Layout = {
		islets = {},
		bridges = {},
		pads = {},
		props = {},
		loot = {},
		chests = {},
		drums = {},
		temple = nil,
		secret = nil,
		spawn = Vector3.new(0, 0, 24),
		gate = Vector3.new(0, 0, -14),
		friend = Vector3.new(0, 0, 3),
		gates = {},
	}
	-- Spots already used on each islet, so props and pads don't sit on each other.
	local used: { [number]: { { pos: Vector3, r: number } } } = {}

	local function reserve(islet: number, pos: Vector3, r: number)
		table.insert(used[islet], { pos = pos, r = r })
	end

	local function add(kind: string, pos: Vector3, radius: number, parent: number?): Islet
		-- Tops sit on Roblox terrain, which comes in four-stud steps.
		local at = Vector3.new(pos.X, math.floor(pos.Y / 4 + 0.5) * 4, pos.Z)
		local islet: Islet = { id = #layout.islets + 1, kind = kind, pos = at, radius = radius, parent = parent }
		table.insert(layout.islets, islet)
		used[islet.id] = {}
		return islet
	end

	local function clear(pos: Vector3, radius: number, from: Islet?): boolean
		for _, other in layout.islets do
			if other.kind ~= "secret" and flat(pos - other.pos).Magnitude < radius + other.radius + 7 then
				return false
			end
		end
		for _, bridge in layout.bridges do
			if toSegment(pos, bridge.a, bridge.b) < radius + 7 then
				return false
			end
		end
		if from then
			for _, other in layout.islets do
				if other.id ~= from.id and other.kind ~= "secret" and toSegment(other.pos, from.pos, pos) < other.radius + 6 then
					return false
				end
			end
		end
		return true
	end

	local function edge(islet: Islet, towards: Vector3, inset: number): Vector3
		local direction = flat(towards - islet.pos).Unit
		return islet.pos + direction * (islet.radius - inset)
	end

	local function pad(from: Islet, to: Islet, hidden: boolean)
		local start = edge(from, to.pos, 6)
		local landing = edge(to, from.pos, to.radius * 0.55)
		-- Never drop anyone into the exit: they'd leave without meaning to.
		local clearOf = flat(landing - layout.gate)
		if to.id == 1 and clearOf.Magnitude < 15 then
			local aside = if clearOf.Magnitude > 0.1 then clearOf.Unit else Vector3.xAxis
			landing = Vector3.new(layout.gate.X, landing.Y, layout.gate.Z) + aside * 15
		end
		table.insert(layout.pads, { from = start, to = landing, islet = from.id, target = to.id, hidden = hidden })
		reserve(from.id, start, 5)
		reserve(to.id, landing, 4)
	end

	local function connect(from: Islet, to: Islet)
		if math.abs(from.pos.Y - to.pos.Y) <= 7 then
			local a, b = edge(from, to.pos, 1.5), edge(to, from.pos, 1.5)
			table.insert(layout.bridges, { a = a, b = b, from = from.id, to = to.id })
			reserve(from.id, a, 7)
			reserve(to.id, b, 7)
			local count = math.floor((b - a).Magnitude / 6)
			for i = 1, count do
				table.insert(layout.loot, { kind = "coin", pos = a:Lerp(b, i / (count + 1)) + Vector3.new(0, 2.5, 0) })
			end
		else
			pad(from, to, false)
			pad(to, from, false)
		end
	end

	-- Finds room for an islet somewhere outward from `from`, looking further away
	-- until something fits.
	local function attach(kind: string, from: Islet, angle: number, radius: number, rise: NumberRange): Islet
		for attempt = 0, 400 do
			local spread = math.min(math.pi, attempt * 0.05)
			local a = angle + rng:NextNumber(-spread, spread)
			local gap = 18 + attempt * 0.6 + rng:NextNumber(0, 8)
			local distance = from.radius + radius + gap
			local y = from.pos.Y + rng:NextNumber(rise.Min, rise.Max)
			local pos = Vector3.new(from.pos.X + math.cos(a) * distance, y, from.pos.Z + math.sin(a) * distance)
			if clear(pos, radius, from) then
				local islet = add(kind, pos, radius, from.id)
				connect(from, islet)
				return islet
			end
		end
		error(`no room for {kind} with seed {seed}`)
	end

	-- A free spot on an islet, or nil when it is full.
	local function spot(islet: Islet, r: number): Vector3?
		for _ = 1, 14 do
			local a = rng:NextNumber(0, 2 * math.pi)
			local d = math.sqrt(rng:NextNumber()) * (islet.radius - r - 1)
			local pos = islet.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			local free = true
			for _, taken in used[islet.id] do
				if flat(pos - taken.pos).Magnitude < taken.r + r then
					free = false
					break
				end
			end
			if free then
				reserve(islet.id, pos, r)
				return pos
			end
		end
		return nil
	end

	local function scatter(islet: Islet, kind: string, count: number, r: number, low: number, high: number)
		for _ = 1, count do
			local scale = rng:NextNumber(low, high)
			local pos = spot(islet, r * scale)
			if pos then
				table.insert(layout.props, { kind = kind, pos = pos, scale = scale, yaw = rng:NextNumber(0, 2 * math.pi), islet = islet.id })
				if kind == "mushroom" then
					-- A gem at the top of the bounce, for the curious.
					table.insert(layout.loot, { kind = "gem", pos = pos + Vector3.new(0, 7 * scale + 15, 0) })
				end
			end
		end
	end

	local function ring(islet: Islet, r: number, count: number)
		for i = 1, count do
			local a = i / count * 2 * math.pi
			table.insert(layout.loot, { kind = "coin", pos = islet.pos + Vector3.new(math.cos(a) * r, 2.5, math.sin(a) * r) })
		end
	end

	local function chest(islet: Islet, kind: string)
		local pos = spot(islet, 4) or islet.pos
		table.insert(layout.chests, { pos = pos, islet = islet.id, kind = kind })
	end

	local hub = add("hub", Vector3.zero, if tutorial then 34 else 42, nil)
	reserve(hub.id, layout.spawn, 7)
	reserve(hub.id, layout.gate, 9)

	if tutorial then
		reserve(hub.id, layout.friend, 7)
		local grove = attach("grove", hub, -math.pi / 2, 22, NumberRange.new(0, 2))
		ring(hub, 22, 10)
		ring(grove, 12, 6)
		for _, islet in { hub, grove } do
			scatter(islet, "tree", 3, 5, 0.9, 1.2)
			scatter(islet, "fern", 5, 2, 0.8, 1.2)
			scatter(islet, "flowers", 5, 2, 0.8, 1.2)
		end
		return layout
	end

	-- First ring: groves all around the hub.
	local groves: { Islet } = {}
	local count = rng:NextInteger(4, 5)
	local turn = rng:NextNumber(0, 2 * math.pi)
	for i = 1, count do
		local angle = turn + (i - 1) / count * 2 * math.pi + rng:NextNumber(-0.15, 0.15)
		-- Every other grove is high enough to need a launch pad.
		local rise = if i % 2 == 0 then NumberRange.new(12, 22) else NumberRange.new(-5, 5)
		table.insert(groves, attach("grove", hub, angle, rng:NextNumber(22, 29), rise))
	end

	local function outward(islet: Islet): number
		return math.atan2(islet.pos.Z, islet.pos.X)
	end

	-- The Drum Temple hangs off one grove, the ridge off another.
	local temple = attach("temple", groves[1], outward(groves[1]), 31, NumberRange.new(-3, 5))
	layout.temple = temple.id
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi
		table.insert(layout.drums, temple.pos + Vector3.new(math.cos(a) * 19, 0, math.sin(a) * 19))
	end
	for _, drum in layout.drums do
		reserve(temple.id, drum, 5)
	end
	reserve(temple.id, temple.pos, 6)

	-- Risky Ridge: tiny stones over nothing, with the best loot at the end.
	local ridgeFrom = groves[3]
	local stones = 4
	local ridgeAngle = outward(ridgeFrom)
	for attempt = 0, 200 do
		local a = ridgeAngle + rng:NextNumber(-1, 1) * math.min(math.pi, attempt * 0.05)
		local direction = Vector3.new(math.cos(a), 0, math.sin(a))
		local start = ridgeFrom.pos + direction * ridgeFrom.radius
		local final = start + direction * (stones * 17 + 8 + 14)
		if clear(final, 14, ridgeFrom) and clear(start + direction * 40, 24, nil) == true or attempt == 200 then
			local previous = ridgeFrom.id
			for i = 1, stones do
				local pos = start + direction * (i * 17 - 5) + Vector3.new(0, i * 2.5, 0)
				local stone = add("stone", pos, 4.5, previous)
				table.insert(layout.loot, { kind = "gem", pos = stone.pos + Vector3.new(0, 3, 0) })
				previous = stone.id
			end
			local peak = add("ridge", final + Vector3.new(0, stones * 2.5 + 2, 0), 14, previous)
			chest(peak, "big")
			ring(peak, 9, 6)
			pad(peak, hub, false)
			reserve(ridgeFrom.id, start, 8)
			break
		end
	end

	-- Two more groves further out.
	table.insert(groves, attach("grove", groves[2], outward(groves[2]), rng:NextNumber(20, 26), NumberRange.new(-6, 6)))
	table.insert(groves, attach("grove", groves[4], outward(groves[4]), rng:NextNumber(20, 26), NumberRange.new(10, 18)))

	-- The secret hideout floats far above a grove. The way up is inside a hollow log.
	local above = groves[rng:NextInteger(1, #groves)]
	local secret = add("secret", above.pos + Vector3.new(0, 78, 0), 17, above.id)
	layout.secret = secret.id
	local log = spot(above, 6) or above.pos
	table.insert(layout.props, { kind = "log", pos = log, scale = 1, yaw = rng:NextNumber(0, 2 * math.pi), islet = above.id })
	table.insert(layout.pads, { from = log, to = secret.pos + Vector3.new(0, 0, 6), islet = above.id, target = secret.id, hidden = true })
	local drop = secret.pos + Vector3.new(0, 0, -11)
	table.insert(layout.pads, { from = drop, to = hub.pos + Vector3.new(0, 0, 14), islet = secret.id, target = hub.id, hidden = false })
	reserve(secret.id, drop, 5)
	chest(secret, "big")
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		table.insert(layout.loot, { kind = "gem", pos = secret.pos + Vector3.new(math.cos(a) * 11, 2.5, math.sin(a) * 11) })
	end

	for _, grove in groves do
		local at = spot(grove, 8)
		if at then
			table.insert(layout.gates, at)
		end
	end

	ring(hub, 30, 14)
	chest(groves[2], "small")
	chest(groves[#groves], "small")
	for _, grove in groves do
		ring(grove, grove.radius * 0.6, 8)
	end
	for _, islet in layout.islets do
		if islet.kind == "hub" or islet.kind == "grove" then
			-- A pond in the jungle, ice in Frostfall, a boost pad in Glitch City.
			scatter(islet, "special", 1, 6.5, 0.8, 1)
			scatter(islet, "mushroom", if islet.kind == "hub" then 2 else rng:NextInteger(1, 2), 5, 0.8, 1.2)
			scatter(islet, if rng:NextNumber() < 0.5 then "tree" else "palm", rng:NextInteger(3, 4), 5, 0.9, 1.4)
			scatter(islet, "fern", 4, 2.2, 0.8, 1.4)
			scatter(islet, "flowers", 3, 2, 0.8, 1.2)
			scatter(islet, "rock", 2, 3, 0.7, 1.3)
			scatter(islet, if rng:NextNumber() < 0.5 then "ruin" else "crystals", 1, 3.4, 0.8, 1.15)
			scatter(islet, "blossom", rng:NextInteger(0, 1), 5, 0.8, 1.1)
		elseif islet.kind == "secret" then
			scatter(islet, "lantern", 3, 1.5, 1, 1.3)
			scatter(islet, "flowers", 4, 2, 0.8, 1.2)
		elseif islet.kind == "temple" then
			scatter(islet, "lantern", 4, 1.5, 1.2, 1.5)
			scatter(islet, "ruin", 3, 3.2, 1, 1.3)
			scatter(islet, "fern", 5, 2.2, 0.8, 1.2)
		end
	end
	return layout
end

return MapLayout
