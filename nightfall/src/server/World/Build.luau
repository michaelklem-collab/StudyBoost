--!strict
-- Turns a list of rooms, doors and furniture into a place you can walk through.
--
-- Rooms are boxes given by their smallest corner and size. Neighbours are one stud apart:
-- each draws its own half of the wall between them, so both sides can look different.
-- North is -Z, south +Z, west -X, east +X.

local CollectionService = game:GetService("CollectionService")

local Looks = require(script.Parent.Looks)

local Build = {}
Build.__index = Build

export type Hole = { from: number, to: number, low: number, high: number }
export type Room = {
	id: string,
	name: string,
	x: number,
	z: number,
	w: number,
	d: number,
	h: number,
	look: string,
	open: boolean?,
	holes: { [string]: { Hole } },
	model: Model,
	center: Vector3,
	doors: { any },
}

local OPPOSITE = { n = "s", s = "n", e = "w", w = "e" }

function Build.new(parent: Instance, origin: Vector3, name: string): any
	local model = Instance.new("Model")
	model.Name = name
	local self = setmetatable({
		model = model,
		parent = parent,
		origin = origin,
		rooms = {},
		order = {},
		doors = {},
		uses = {},
		spots = {}, -- named places: posts for the Watcher, vents, hiding places
		lamps = {},
		loose = {}, -- furniture that may move when nobody looks
		hides = {},
		blanks = {}, -- walls where writing can turn up
		era = "now",
	}, Build)
	return self
end

function Build.part(self: any, parent: Instance, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

function Build.room(self: any, id: string, x: number, z: number, w: number, d: number, look: string, extra: any?): Room
	local more = extra or {}
	local h = more.h or 11
	local model = Instance.new("Model")
	model.Name = id
	model.Parent = self.model
	local room: Room = {
		id = id,
		name = more.name or id,
		x = x,
		z = z,
		w = w,
		d = d,
		h = h,
		look = look,
		open = more.open,
		bare = more.bare,
		pit = more.pit, -- no floor: something else holds you up
		holes = { n = {}, s = {}, e = {}, w = {} },
		model = model,
		center = self.origin + Vector3.new(x + w / 2, 0, z + d / 2),
		doors = {},
	} :: any
	assert(not self.rooms[id], `Two rooms called {id}`)
	self.rooms[id] = room
	table.insert(self.order, room)
	return room
end

-- A place in a room, measured from its north-west corner, turned by `turn` degrees.
-- At 0 things face south.
function Build.at(self: any, room: string, x: number, z: number, turn: number?, y: number?): CFrame
	local r = self.rooms[room]
	assert(r, `No room {room}`)
	return CFrame.new(self.origin + Vector3.new(r.x + x, y or 0, r.z + z)) * CFrame.Angles(0, math.rad((turn or 0) + 180), 0)
end

-- Which side of `a` faces `b`, and where the wall between them runs.
local function between(a: Room, b: Room): (string, number)
	if math.abs(a.z + a.d + 1 - b.z) < 0.01 then
		return "s", a.z + a.d + 0.5
	elseif math.abs(b.z + b.d + 1 - a.z) < 0.01 then
		return "n", a.z - 0.5
	elseif math.abs(a.x + a.w + 1 - b.x) < 0.01 then
		return "e", a.x + a.w + 0.5
	elseif math.abs(b.x + b.w + 1 - a.x) < 0.01 then
		return "w", a.x - 0.5
	end
	error(`{a.id} and {b.id} don't share a wall`)
end

-- Cuts the same hole in both walls. `at` is where along the wall, in level coordinates.
function Build.hole(self: any, a: string, b: string, at: number, width: number, low: number, high: number): (string, CFrame)
	local ra, rb = self.rooms[a], self.rooms[b]
	assert(ra and rb, `No room {if ra then b else a}`)
	local side, line = between(ra, rb)
	local hole = { from = at - width / 2, to = at + width / 2, low = low, high = high }
	for _, r in { ra, rb } do
		local across = side == "n" or side == "s"
		local start, stop = if across then r.x else r.z, if across then r.x + r.w else r.z + r.d
		assert(hole.from >= start and hole.to <= stop, `The hole between {a} and {b} misses {r.id}`)
	end
	table.insert(ra.holes[side], hole)
	table.insert(rb.holes[OPPOSITE[side]], hole)
	-- Facing from a into b.
	local face: CFrame
	if side == "n" or side == "s" then
		face = CFrame.new(self.origin + Vector3.new(at, 0, line)) * CFrame.Angles(0, if side == "n" then 0 else math.pi, 0)
	else
		face = CFrame.new(self.origin + Vector3.new(line, 0, at)) * CFrame.Angles(0, if side == "w" then math.pi / 2 else -math.pi / 2, 0)
	end
	return side, face
end

function Build.window(self: any, a: string, b: string, at: number, width: number, low: number?, high: number?)
	local bottom, top = low or 3, high or 8
	local _, face = self:hole(a, b, at, width, bottom, top)
	local model = Instance.new("Model")
	model.Name = "Window"
	local glass = self:part(model, Vector3.new(width, top - bottom, 0.12), face * CFrame.new(0, (top + bottom) / 2, 0), Color3.fromRGB(150, 172, 168), Enum.Material.Glass, true)
	glass.Transparency = 0.72
	glass.Reflectance = 0.08
	glass.CanQuery = false -- you can be seen through it
	glass.CastShadow = false
	local frame = Color3.fromRGB(44, 46, 44)
	for _, y in { bottom, top } do
		self:part(model, Vector3.new(width + 0.5, 0.3, 1.3), face * CFrame.new(0, y, 0), frame, Enum.Material.Metal)
	end
	for _, s in { -1, 1 } do
		self:part(model, Vector3.new(0.3, top - bottom, 1.3), face * CFrame.new(s * width / 2, (top + bottom) / 2, 0), frame, Enum.Material.Metal)
	end
	model.Parent = self.rooms[a].model
	return face
end

local DOORS: { [string]: any } = {
	wood = { color = Color3.fromRGB(86, 62, 44), material = Enum.Material.Wood, frame = Color3.fromRGB(58, 44, 34), pane = false },
	office = { color = Color3.fromRGB(104, 82, 58), material = Enum.Material.Wood, frame = Color3.fromRGB(52, 50, 46), pane = true },
	steel = { color = Color3.fromRGB(78, 88, 86), material = Enum.Material.Metal, frame = Color3.fromRGB(46, 50, 50), pane = false },
	rust = { color = Color3.fromRGB(104, 74, 58), material = Enum.Material.CorrodedMetal, frame = Color3.fromRGB(62, 52, 46), pane = false },
	lab = { color = Color3.fromRGB(150, 160, 152), material = Enum.Material.Metal, frame = Color3.fromRGB(70, 78, 76), pane = true },
	shutter = { color = Color3.fromRGB(92, 92, 86), material = Enum.Material.DiamondPlate, frame = Color3.fromRGB(150, 118, 40), pane = false },
}

-- kind "open" leaves just the frame.
function Build.door(self: any, id: string, a: string, b: string, at: number, kind: string, extra: any?): any
	local more = extra or {}
	local width, height = more.w or 4.4, more.h or 7.8
	local _, face = self:hole(a, b, at, width, 0, height)
	local ra, rb = self.rooms[a], self.rooms[b]
	local style = DOORS[kind] or DOORS[more.frame or "steel"]
	local model = Instance.new("Model")
	model.Name = "Door"
	for _, s in { -1, 1 } do
		self:part(model, Vector3.new(0.4, height + 0.2, 1.4), face * CFrame.new(s * (width / 2 + 0.05), height / 2, 0), style.frame, Enum.Material.Metal)
	end
	self:part(model, Vector3.new(width + 0.5, 0.45, 1.4), face * CFrame.new(0, height, 0), style.frame, Enum.Material.Metal)
	self:part(model, Vector3.new(width, 0.06, 1.1), face * CFrame.new(0, 0.03, 0), Color3.fromRGB(52, 52, 50), Enum.Material.DiamondPlate)
	local door = {
		id = id,
		a = ra,
		b = rb,
		at = face.Position,
		face = face,
		width = width,
		kind = kind,
		model = model,
		open = kind == "open",
		locked = more.locked == true,
		leaves = {},
		label = more.label,
		silent = false,
	} :: any
	if kind ~= "open" then
		local double = width > 5.5 and kind ~= "shutter"
		local sides = if double then { -1, 1 } else { 0 }
		for _, s in sides do
			local w = if double then width / 2 else width
			local x = s * width / 4
			local leaf = Instance.new("Model")
			leaf.Name = "Leaf"
			local hinge = face * CFrame.new(if s == 1 then width / 2 else -width / 2, 0, 0)
			local function add(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, solid: boolean?): Part
				local p = self:part(leaf, size, face * CFrame.new(x, 0, 0) * offset, color, material, solid)
				return p
			end
			if style.pane then
				-- Around a small window.
				add(Vector3.new(w - 0.06, 4.4, 0.28), CFrame.new(0, 2.2, 0), style.color, style.material, true)
				add(Vector3.new(w - 0.06, height - 6.9, 0.28), CFrame.new(0, (height + 6.9) / 2, 0), style.color, style.material, true)
				for _, k in { -1, 1 } do
					add(Vector3.new(w * 0.24, 2.5, 0.28), CFrame.new(k * w * 0.37, 5.65, 0), style.color, style.material, true)
				end
				local pane = add(Vector3.new(w * 0.52, 2.5, 0.1), CFrame.new(0, 5.65, 0), Color3.fromRGB(140, 160, 156), Enum.Material.Glass, false)
				pane.Transparency = 0.6
			else
				add(Vector3.new(w - 0.06, height - 0.1, 0.28), CFrame.new(0, height / 2, 0), style.color, style.material, true)
				if kind == "wood" then
					for _, y in { 2.1, 5.4 } do
						add(Vector3.new(w - 1.3, 2.4, 0.36), CFrame.new(0, y, 0), style.color:Lerp(Color3.new(), 0.18), style.material)
					end
				elseif kind == "shutter" then
					for y = 0.8, height - 0.4, 1.3 do
						add(Vector3.new(w - 0.1, 0.14, 0.4), CFrame.new(0, y, 0), style.color:Lerp(Color3.new(), 0.35), Enum.Material.Metal)
					end
				else
					add(Vector3.new(w - 0.5, 0.16, 0.36), CFrame.new(0, 2.6, 0), style.color:Lerp(Color3.new(), 0.25), Enum.Material.Metal)
					add(Vector3.new(w - 0.5, 0.16, 0.36), CFrame.new(0, 5.4, 0), style.color:Lerp(Color3.new(), 0.25), Enum.Material.Metal)
				end
			end
			if kind ~= "shutter" then
				add(Vector3.new(w - 0.3, 0.7, 0.32), CFrame.new(0, 0.45, 0), Color3.fromRGB(96, 92, 80), Enum.Material.Metal)
				local handle = if s == 1 then -w / 2 + 0.45 else w / 2 - 0.45
				add(Vector3.new(0.6, 0.16, 0.7), CFrame.new(handle, 3.5, 0), Color3.fromRGB(156, 142, 110), Enum.Material.Metal)
			end
			leaf:SetAttribute("Hinge", hinge)
			leaf:SetAttribute("Swing", if kind == "shutter" then 0 elseif s == 1 then -1 else 1)
			leaf:SetAttribute("Rise", if kind == "shutter" then height - 0.6 else 0)
			leaf.Parent = model
			table.insert(door.leaves, leaf)
		end
		model:SetAttribute("Open", false)
		model:SetAttribute("Kind", kind)
		CollectionService:AddTag(model, "Door")
	end
	model.Parent = ra.model
	self.doors[id] = door
	table.insert(ra.doors, door)
	table.insert(rb.doors, door)
	return door
end

-- One wall, in pieces around its holes.
local function wall(self: any, room: Room, side: string)
	local look: any = Looks[room.look]
	local fence: any = look.fence
	if room.open and fence ~= nil then
		local _ = (fence :: any)(self, room, side)
		return
	end
	local across = side == "n" or side == "s"
	local start, stop = if across then room.x else room.z, if across then room.x + room.w else room.z + room.d
	local line = if side == "n" then room.z elseif side == "s" then room.z + room.d elseif side == "w" then room.x else room.x + room.w
	local out = if side == "n" or side == "w" then -1 else 1
	local T = 0.5

	local function slab(from: number, to: number, low: number, high: number, thick: number, into: number, color: Color3, material: Enum.Material, solid: boolean?): Part?
		if to - from < 0.02 or high - low < 0.02 then
			return nil
		end
		-- North and south walls run past the corners so there is no gap.
		local a = if across and from == start then from - T else from
		local b = if across and to == stop then to + T else to
		local mid = line + out * (thick / 2 - into)
		local size = if across then Vector3.new(b - a, high - low, thick) else Vector3.new(thick, high - low, b - a)
		local at = if across then Vector3.new((a + b) / 2, (low + high) / 2, mid) else Vector3.new(mid, (low + high) / 2, (a + b) / 2)
		local p = self:part(room.model, size, CFrame.new(self.origin + at), color, material, solid)
		return p
	end
	local band = look.band or 0
	local function piece(from: number, to: number, low: number, high: number)
		if look.low and low < band then
			slab(from, to, low, math.min(band, high), T, 0, look.low[2], look.low[1], true)
			if high > band then
				slab(from, to, band, high, T, 0, look.high[2], look.high[1], true)
				if look.rail then
					slab(from, to, band - 0.12, band + 0.12, 0.14, 0.14, look.rail, Enum.Material.SmoothPlastic)
				end
			end
		else
			slab(from, to, low, high, T, 0, look.high[2], look.high[1], true)
		end
		if low == 0 and look.skirt then
			slab(from, to, 0, 0.55, 0.12, 0.12, look.skirt, Enum.Material.SmoothPlastic)
		end
		if high == room.h and look.cornice then
			slab(from, to, room.h - 0.4, room.h, 0.2, 0.2, look.cornice, Enum.Material.SmoothPlastic)
		end
	end
	local holes = room.holes[side]
	table.sort(holes, function(p: any, q: any)
		return p.from < q.from
	end)
	local at = start
	for _, hole in holes do
		assert(hole.from >= at - 0.01, `Holes overlap in {room.id}`)
		if hole.from - at > 0.02 then
			piece(at, hole.from, 0, room.h)
			if hole.from - at > 9 and not look.fence then
				table.insert(self.blanks, { room = room.id, side = side, at = (at + hole.from) / 2, width = hole.from - at })
			end
		end
		if hole.low > 0 then
			piece(hole.from, hole.to, 0, hole.low)
		end
		piece(hole.from, hole.to, hole.high, room.h)
		at = hole.to
	end
	piece(at, stop, 0, room.h)
	if stop - at > 9 then
		table.insert(self.blanks, { room = room.id, side = side, at = (at + stop) / 2, width = stop - at })
	end
end

-- Where something hung on a wall goes: `along` from the wall's start, facing the room.
function Build.onWall(self: any, id: string, side: string, along: number, y: number, off: number?): CFrame
	local r = self.rooms[id]
	assert(r, `No room {id}`)
	local gap = off or 0.05
	if side == "n" then
		return CFrame.new(self.origin + Vector3.new(r.x + along, y, r.z + gap)) * CFrame.Angles(0, math.pi, 0)
	elseif side == "s" then
		return CFrame.new(self.origin + Vector3.new(r.x + along, y, r.z + r.d - gap))
	elseif side == "w" then
		return CFrame.new(self.origin + Vector3.new(r.x + gap, y, r.z + along)) * CFrame.Angles(0, -math.pi / 2, 0)
	end
	return CFrame.new(self.origin + Vector3.new(r.x + r.w - gap, y, r.z + along)) * CFrame.Angles(0, math.pi / 2, 0)
end

-- Words on a surface. The sheet itself can be seen or not.
-- The biggest size, up to `size`, at which the words stay on the sheet.
local function fitted(words: string, w: number, h: number, size: number): number
	while size > 6 do
		local lines, wide = 0, false
		for _, line in string.split(words, "\n") do
			local x = 0
			lines += 1
			for _, word in string.split(line, " ") do
				local long = #word * size * 0.55
				wide = wide or long > w
				if x > 0 and x + long > w then
					lines += 1
					x = 0
				end
				x += long + size * 0.5
			end
		end
		if not wide and lines * size <= h then
			break
		end
		size -= 1
	end
	return size
end

function Build.text(self: any, parent: Instance, at: CFrame, w: number, h: number, words: string, extra: any?): Part
	local more = extra or {}
	local sheet = self:part(parent, Vector3.new(w, h, 0.04), at, more.paper or Color3.new(), more.material or Enum.Material.SmoothPlastic)
	sheet.Transparency = if more.paper then 0 else 1
	sheet.CastShadow = false
	sheet.Name = more.name or "Words"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = more.pixels or 40
	gui.LightInfluence = more.lit or 1
	gui.MaxDistance = more.reach or 90
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = more.font or Enum.Font.SpecialElite
	label.TextSize = fitted(words, w * gui.PixelsPerStud, h * gui.PixelsPerStud, more.size or 24)
	label.TextColor3 = more.color or Color3.fromRGB(206, 198, 176)
	label.TextTransparency = more.fade or 0
	label.TextWrapped = true
	label.Text = words
	label.TextXAlignment = more.align or Enum.TextXAlignment.Center
	label.TextYAlignment = more.valign or Enum.TextYAlignment.Center
	label.Rotation = more.tilt or 0
	label.Parent = gui
	gui.Parent = sheet
	return sheet
end

-- Something you can use. The run listens to `id`.
function Build.use(self: any, id: string, at: CFrame | BasePart, words: string, extra: any?): any
	local more = extra or {}
	local anchor: BasePart
	if typeof(at) == "CFrame" then
		anchor = self:part(more.parent or self.model, Vector3.new(0.3, 0.3, 0.3), at, Color3.new())
		anchor.Transparency = 1
		anchor.Name = "Use"
	else
		anchor = at :: BasePart
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = id
	prompt.ActionText = words
	prompt.ObjectText = more.object or ""
	prompt.HoldDuration = more.hold or 0
	prompt.MaxActivationDistance = more.reach or 7
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = more.off ~= true
	prompt.Parent = anchor
	assert(not self.uses[id], `Two things called {id}`)
	local use = { id = id, prompt = prompt, anchor = anchor, once = more.once }
	self.uses[id] = use
	return use
end

function Build.spot(self: any, kind: string, room: string, x: number, z: number, turn: number?, y: number?)
	self.spots[kind] = self.spots[kind] or {}
	table.insert(self.spots[kind], { room = room, at = self:at(room, x, z, turn, y) })
end

local LAMPS: { [string]: any } = {
	tube = { color = Color3.fromRGB(214, 232, 218), range = 26, bright = 1.5 },
	warm = { color = Color3.fromRGB(255, 214, 160), range = 26, bright = 1.6 },
	cage = { color = Color3.fromRGB(255, 176, 98), range = 22, bright = 1.4 },
	red = { color = Color3.fromRGB(255, 58, 40), range = 20, bright = 1.6 },
	cold = { color = Color3.fromRGB(150, 196, 220), range = 30, bright = 1.3 },
	post = { color = Color3.fromRGB(255, 178, 104), range = 54, bright = 4.2 },
	screen = { color = Color3.fromRGB(128, 200, 176), range = 12, bright = 1 },
	fill = { color = Color3.fromRGB(255, 214, 160), range = 24, bright = 0.8 }, -- light with nothing to see it come from
}

-- A light. `zone` is what a switch turns on; `mode` is on, off, flicker or dying.
function Build.lamp(self: any, room: string, x: number, z: number, kind: string, zone: string, mode: string, extra: any?): Model
	local r = self.rooms[room]
	local more = extra or {}
	local info = LAMPS[kind]
	local y = more.y or r.h
	local at = self:at(room, x, z, (more.turn or 0) + 180, y)
	local model = Instance.new("Model")
	model.Name = "Lamp"
	local glow: Part
	local dark = Color3.fromRGB(70, 72, 68)
	if kind == "tube" or kind == "warm" then
		self:part(model, Vector3.new(1.7, 0.22, 5), at * CFrame.new(0, -0.11, 0), Color3.fromRGB(150, 150, 140), Enum.Material.Metal)
		glow = self:part(model, Vector3.new(1.1, 0.12, 4.5), at * CFrame.new(0, -0.26, 0), info.color, Enum.Material.Neon)
	elseif kind == "cage" or kind == "red" then
		self:part(model, Vector3.new(0.9, 0.3, 0.9), at * CFrame.new(0, -0.15, 0), dark, Enum.Material.Metal)
		glow = self:part(model, Vector3.new(0.7, 0.9, 0.7), at * CFrame.new(0, -0.7, 0), info.color, Enum.Material.Neon)
		glow.Shape = Enum.PartType.Ball
		for i = 0, 3 do
			local a = CFrame.Angles(0, i * math.pi / 2, 0)
			self:part(model, Vector3.new(0.06, 1, 0.06), at * a * CFrame.new(0.42, -0.72, 0), dark, Enum.Material.Metal)
		end
	elseif kind == "post" then
		self:part(model, Vector3.new(0.5, y, 0.5), at * CFrame.new(0, -y / 2, 0), dark, Enum.Material.Metal, true)
		self:part(model, Vector3.new(0.4, 0.4, 5), at * CFrame.new(0, -0.1, -2.2), dark, Enum.Material.Metal)
		glow = self:part(model, Vector3.new(0.9, 0.2, 1.8), at * CFrame.new(0, -0.35, -4), info.color, Enum.Material.Neon)
	elseif kind == "screen" or kind == "fill" then
		glow = self:part(model, Vector3.new(0.1, 0.1, 0.1), at, info.color, Enum.Material.Neon)
		glow.Transparency = 1
	else
		self:part(model, Vector3.new(2.6, 0.4, 2.6), at * CFrame.new(0, -0.2, 0), dark, Enum.Material.Metal)
		glow = self:part(model, Vector3.new(2, 0.15, 2), at * CFrame.new(0, -0.45, 0), info.color, Enum.Material.Neon)
	end
	glow.Name = "Glow"
	glow.CastShadow = false
	local light: any
	if kind == "tube" or kind == "warm" or kind == "cold" or kind == "post" then
		light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 150
	else
		light = Instance.new("PointLight")
	end
	light.Name = "Light"
	light.Color = info.color
	light.Range = more.range or info.range
	light.Brightness = more.bright or info.bright
	light.Shadows = false
	light.Enabled = mode ~= "off"
	light.Parent = glow
	model:SetAttribute("Zone", zone)
	model:SetAttribute("Mode", mode)
	model:SetAttribute("Bright", light.Brightness)
	model:SetAttribute("Room", room)
	CollectionService:AddTag(model, "Lamp")
	model.Parent = r.model
	table.insert(self.lamps, { model = model, zone = zone, room = room, at = glow.Position, first = mode })
	return model
end

-- A row or grid of the same lamp, evenly spread.
function Build.lampGrid(self: any, room: string, nx: number, nz: number, kind: string, zone: string, modes: { string }, extra: any?)
	local r = self.rooms[room]
	local n = 0
	for i = 1, nx do
		for j = 1, nz do
			n += 1
			self:lamp(room, r.w * (i - 0.5) / nx, r.d * (j - 0.5) / nz, kind, zone, modes[(n - 1) % #modes + 1], extra)
		end
	end
end

function Build.put(self: any, kind: string, room: string, x: number, z: number, turn: number?, extra: any?): Model
	local Props = require(script.Parent.Props) :: any
	local more = extra or {}
	local make: any = Props[kind]
	assert(make ~= nil, `No furniture called {kind}`)
	local model = Instance.new("Model")
	model.Name = kind
	local at = if more.at then more.at else self:at(room, x, z, turn, more.y)
	local _ = (make :: any)(self, model, at, more)
	model.WorldPivot = at -- turns and scales about its own feet
	model.Parent = self.rooms[room].model
	if more.loose then
		table.insert(self.loose, { model = model, room = room, kind = kind, home = at })
	end
	if more.tag then
		model:SetAttribute("Era", more.tag)
		CollectionService:AddTag(model, "Era")
	end
	return model
end

local Lore = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Lore)

-- Something to find. Letters painted in the dark only show when no light is on them.
function Build.evidence(self: any, id: string, at: CFrame, extra: any?)
	local item = Lore.byId[id]
	assert(item, `No evidence called {id}`)
	local more = extra or {}
	local model = Instance.new("Model")
	model.Name = "Evidence"
	local words = "Read"
	if item.kind == "mark" then
		self:text(model, at, 2.6, 2.6, item.letter :: string, { font = Enum.Font.IndieFlower, size = 96, color = Color3.fromRGB(130, 255, 214), lit = 0, tilt = -7 })
		local tally = string.rep("I ", table.find(Lore.marks, id) :: number)
		self:text(model, at * CFrame.new(0, -1.6, 0), 2.6, 0.8, tally, { font = Enum.Font.IndieFlower, size = 26, color = Color3.fromRGB(130, 255, 214), lit = 0 })
		CollectionService:AddTag(model, "Mark")
		words = "Look closer"
	elseif item.kind == "tape" then
		self:part(model, Vector3.new(1.2, 0.35, 0.8), at * CFrame.new(0, 0.18, 0), Color3.fromRGB(44, 44, 46), Enum.Material.SmoothPlastic)
		self:part(model, Vector3.new(0.7, 0.06, 0.4), at * CFrame.new(-0.12, 0.38, 0.05), Color3.fromRGB(110, 116, 116), Enum.Material.Glass)
		self:part(model, Vector3.new(0.14, 0.09, 0.14), at * CFrame.new(0.46, 0.38, 0.1), Color3.fromRGB(230, 50, 40), Enum.Material.Neon)
		words = "Play"
	elseif item.kind == "photo" then
		self:part(model, Vector3.new(1, 0.04, 0.8), at * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(206, 200, 184), Enum.Material.SmoothPlastic)
		self:part(model, Vector3.new(0.84, 0.05, 0.6), at * CFrame.new(0, 0.035, 0) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(84, 72, 58), Enum.Material.SmoothPlastic)
		words = "Look"
	else
		local book = item.kind == "diary"
		self:part(
			model,
			Vector3.new(if book then 0.8 else 0.9, if book then 0.16 else 0.03, 1.15),
			at * CFrame.new(0, if book then 0.08 else 0.03, 0) * CFrame.Angles(0, -0.25, 0),
			if book then Color3.fromRGB(70, 34, 30) else Color3.fromRGB(222, 212, 184),
			Enum.Material.SmoothPlastic
		)
	end
	model.Parent = more.parent or self.model
	model:SetAttribute("Evidence", id)
	CollectionService:AddTag(model, "Evidence")
	self:use("ev:" .. id, at * CFrame.new(0, 0.3, 0), words, { parent = model, reach = 6 })
	self.evidenceAt = self.evidenceAt or {}
	self.evidenceAt[id] = at
end

-- Builds floors, walls and ceilings, once every hole is known.
function Build.finish(self: any): any
	for _, room in self.order do
		local look = Looks[room.look]
		local slab = Vector3.new(room.w + 1, 1, room.d + 1)
		local mid = room.center
		if not (room :: any).pit then
			local floor = self:part(room.model, slab, CFrame.new(mid - Vector3.new(0, 0.5, 0)), look.floor[2], look.floor[1], true)
			floor.Name = "Floor"
			floor.Reflectance = look.floor[3] or 0
		end
		if not room.open then
			local top = self:part(room.model, slab, CFrame.new(mid + Vector3.new(0, room.h + 0.5, 0)), look.ceil[2], look.ceil[1], true)
			top.Name = "Ceiling"
		end
		for _, side in { "n", "s", "w", "e" } do
			wall(self, room, side)
		end
		local dress: any = look.dress
		if dress ~= nil and not (room :: any).bare then
			local _ = (dress :: any)(self, room)
		end
		room.model:SetAttribute("Step", look.step)
		room.model:SetAttribute("Reverb", look.reverb)
		room.model:SetAttribute("Name", room.name)
		room.model:SetAttribute("From", self.origin + Vector3.new(room.x, 0, room.z))
		room.model:SetAttribute("To", self.origin + Vector3.new(room.x + room.w, room.h, room.z + room.d))
		CollectionService:AddTag(room.model, "Room")
	end
	self.model.Parent = self.parent
	return self
end

-- Moves a door, for everyone. False if it was already like that.
function Build.swing(self: any, id: string, open: boolean): boolean
	local door = self.doors[id]
	if door.kind == "open" or door.open == open then
		return false
	end
	door.open = open
	door.model:SetAttribute("Open", open)
	for _, leaf in door.leaves do
		for _, p in leaf:GetChildren() do
			if p:IsA("BasePart") and (p:GetAttribute("Solid") or p.CanCollide) then
				p:SetAttribute("Solid", true)
				p.CanCollide = not open
				p.CanQuery = not open
			end
		end
	end
	return true
end

function Build.roomAt(self: any, at: Vector3): Room?
	local p = at - self.origin
	for _, r in self.order do
		if p.X >= r.x - 0.5 and p.X <= r.x + r.w + 0.5 and p.Z >= r.z - 0.5 and p.Z <= r.z + r.d + 0.5 then
			return r
		end
	end
	return nil
end

return Build
