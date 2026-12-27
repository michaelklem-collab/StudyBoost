--!strict
-- Creature bodies, built from primitives. One table of parts per creature.
--
-- Space: feet at y = 0, facing -Z, about 3 to 5 studs tall.
-- `tag` picks how the animator moves a part, `pivot` is the joint it turns around.
-- `stage` hides a part until that evolution stage.

export type PartSpec = {
	shape: string, -- "ball" | "box" | "cyl" (stands upright) | "wedge"
	size: Vector3,
	pos: Vector3,
	rot: Vector3, -- degrees
	color: Color3,
	tag: string?,
	pivot: Vector3?,
	stage: number,
	glow: boolean,
	keep: boolean, -- mutations leave this part's colour alone (eyes, teeth)
	clear: number,
}

export type Opts = {
	tag: string?,
	pivot: Vector3?,
	rot: Vector3?,
	stage: number?,
	glow: boolean?,
	keep: boolean?,
	clear: number?,
}

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(38, 28, 58)
local GOLD = Color3.fromRGB(255, 204, 64)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

type Body = { PartSpec }

local function put(body: Body, shape: string, pos: Vector3, size: Vector3, color: Color3, opts: Opts?)
	local o: Opts = opts or {}
	table.insert(body, {
		shape = shape,
		size = size,
		pos = pos,
		rot = o.rot or Vector3.zero,
		color = color,
		tag = o.tag,
		pivot = o.pivot,
		stage = o.stage or 1,
		glow = o.glow == true,
		keep = o.keep == true,
		clear = o.clear or 0,
	})
end

local function ball(body: Body, pos: Vector3, size: Vector3, color: Color3, opts: Opts?)
	put(body, "ball", pos, size, color, opts)
end
local function box(body: Body, pos: Vector3, size: Vector3, color: Color3, opts: Opts?)
	put(body, "box", pos, size, color, opts)
end
local function cyl(body: Body, pos: Vector3, wide: number, tall: number, color: Color3, opts: Opts?)
	put(body, "cyl", pos, v(wide, tall, wide), color, opts)
end

-- The same part on both sides, with L and R tags.
local function pair(body: Body, shape: string, pos: Vector3, size: Vector3, color: Color3, opts: Opts?)
	local o: Opts = opts or {}
	for _, side in { -1, 1 } do
		local rot = o.rot or Vector3.zero
		local pivot = o.pivot
		local mine: Opts = {
			tag = if o.tag then o.tag .. (if side < 0 then "L" else "R") else nil,
			pivot = if pivot then v(pivot.X * side, pivot.Y, pivot.Z) else nil,
			rot = v(rot.X, rot.Y * side, rot.Z * side),
			stage = o.stage,
			glow = o.glow,
			keep = o.keep,
			clear = o.clear,
		}
		put(body, shape, v(pos.X * side, pos.Y, pos.Z), size, color, mine)
	end
end

-- Big friendly eyes: white, pupil, glint. `pos` is the right eye.
local function eyes(body: Body, pos: Vector3, size: number, pupil: Color3?, tag: string?)
	pair(body, "ball", pos, v(size, size * 1.12, size * 0.6), WHITE, { keep = true })
	pair(body, "ball", pos + v(-size * 0.06, 0, -size * 0.2), v(size * 0.56, size * 0.68, size * 0.35), pupil or INK, { keep = true })
	pair(body, "ball", pos + v(-size * 0.16, size * 0.18, -size * 0.34), v(size * 0.2, size * 0.2, size * 0.12), WHITE, { keep = true })
end

local function blush(body: Body, pos: Vector3, size: number)
	pair(body, "ball", pos, v(size, size * 0.6, size * 0.3), rgb(255, 130, 160), { keep = true })
end

local function smile(body: Body, pos: Vector3, wide: number)
	ball(body, pos, v(wide, wide * 0.55, 0.3), INK, { keep = true })
	ball(body, pos + v(0, -wide * 0.12, -0.06), v(wide * 0.6, wide * 0.28, 0.25), rgb(255, 110, 130), { keep = true })
end

local function crown(body: Body, y: number, r: number, color: Color3, stage: number)
	cyl(body, v(0, y, 0), r * 2, r * 0.6, color, { stage = stage })
	for i = 1, 6 do
		local a = i / 6 * 2 * math.pi
		ball(body, v(math.cos(a) * r * 0.85, y + r * 0.55, math.sin(a) * r * 0.85), v(r * 0.42, r * 0.8, r * 0.42), color, { stage = stage })
		ball(body, v(math.cos(a) * r * 0.85, y + r * 1.0, math.sin(a) * r * 0.85), v(r * 0.26, r * 0.26, r * 0.26), rgb(255, 90, 130), { stage = stage, keep = true })
	end
end

local shapes: { [string]: Body } = {}

local function creature(id: string, build: (Body) -> ())
	local body: Body = {}
	build(body)
	shapes[id] = body
end

creature("blobble", function(b)
	local green, dark = rgb(120, 226, 120), rgb(64, 178, 92)
	ball(b, v(0, 1.5, 0), v(3.6, 3, 3.4), green, { clear = 0.12 })
	ball(b, v(0, 0.6, 0), v(4.1, 1.3, 3.9), dark, { clear = 0.12 })
	ball(b, v(-0.9, 2.5, -0.6), v(0.8, 0.5, 0.5), rgb(220, 255, 214))
	eyes(b, v(0.68, 1.9, -1.5), 0.95)
	smile(b, v(0, 1.15, -1.72), 0.9)
	cyl(b, v(0, 3.2, 0), 0.22, 0.9, dark, { tag = "sway", pivot = v(0, 2.8, 0) })
	ball(b, v(0, 3.8, 0), v(0.7, 0.7, 0.7), rgb(255, 226, 92), { tag = "sway", pivot = v(0, 2.8, 0) })
	blush(b, v(1.2, 1.4, -1.35), 0.6)
	pair(b, "ball", v(1.7, 0.7, -0.6), v(1, 1, 1), green, { stage = 2 })
	ball(b, v(0, 1.2, 1.7), v(1.3, 1.3, 1.3), green, { stage = 2, tag = "tail", pivot = v(0, 1.2, 1.2) })
	crown(b, 3, 0.75, rgb(255, 150, 200), 3)
end)

creature("rockroach", function(b)
	local stone, dark, gem = rgb(158, 150, 172), rgb(104, 96, 124), rgb(92, 214, 255)
	ball(b, v(0, 1.1, 0.3), v(3, 1.6, 4), dark)
	box(b, v(0, 1.75, 0.5), v(2.5, 0.9, 3), stone, { rot = v(4, 0, 3) })
	box(b, v(0.3, 2.2, 0.9), v(1.5, 0.8, 1.6), stone, { rot = v(-6, 22, 0) })
	ball(b, v(0, 1.2, -1.9), v(1.7, 1.4, 1.3), dark)
	eyes(b, v(0.5, 1.6, -2.4), 0.7)
	for i = -1, 1 do
		pair(b, "cyl", v(1.7, 0.55, i * 1.1 + 0.2), v(0.28, 1.3, 0.28), INK, { rot = v(0, 0, 38), tag = if i == 0 then "legB" else "leg", pivot = v(1.2, 1, i * 1.1 + 0.2) })
	end
	pair(b, "cyl", v(0.5, 2.5, -2.4), v(0.14, 1.5, 0.14), INK, { rot = v(-28, 0, -22), tag = "ear", pivot = v(0.35, 1.9, -2.1) })
	box(b, v(-0.6, 2.4, 0.4), v(0.6, 1, 0.6), gem, { rot = v(12, 30, 18), glow = true })
	box(b, v(0.8, 2.8, 1.2), v(0.7, 1.4, 0.7), gem, { rot = v(-14, 10, -16), glow = true, stage = 2 })
	box(b, v(-0.2, 2.9, 1.6), v(0.8, 1.9, 0.8), rgb(255, 110, 200), { rot = v(-26, 40, 8), glow = true, stage = 3 })
	pair(b, "box", v(1.2, 2.3, -0.2), v(0.5, 1.1, 0.5), rgb(255, 214, 90), { rot = v(0, 20, -28), glow = true, stage = 3 })
end)

creature("fernip", function(b)
	local cream, purple, leaf = rgb(255, 240, 220), rgb(214, 130, 206), rgb(92, 196, 92)
	ball(b, v(0, 1.7, 0), v(2.8, 2.7, 2.7), cream)
	ball(b, v(0, 2.35, 0), v(2.6, 1.7, 2.5), purple)
	cyl(b, v(0, 0.35, 0), 0.4, 0.9, cream)
	pair(b, "ball", v(0.7, 0.3, -0.1), v(0.8, 0.6, 1), cream, { tag = "leg", pivot = v(0.7, 0.8, 0) })
	eyes(b, v(0.55, 1.85, -1.2), 0.75)
	pair(b, "box", v(0.6, 2.5, -1.32), v(0.8, 0.18, 0.2), INK, { rot = v(0, 0, 18), keep = true })
	ball(b, v(0, 1.2, -1.28), v(0.5, 0.22, 0.2), INK, { keep = true })
	for i = 0, 4 do
		local a = i / 5 * 2 * math.pi
		ball(b, v(math.cos(a) * 0.9, 3.8, math.sin(a) * 0.9), v(0.5, 2, 0.9), leaf, { rot = v(math.sin(a) * 36, 0, -math.cos(a) * 36), tag = "sway", pivot = v(0, 3, 0) })
	end
	for i = 0, 5 do
		local a = (i + 0.5) / 6 * 2 * math.pi
		ball(b, v(math.cos(a) * 1.7, 4, math.sin(a) * 1.7), v(0.5, 2.6, 0.9), rgb(130, 224, 110), { rot = v(math.sin(a) * 58, 0, -math.cos(a) * 58), tag = "sway", pivot = v(0, 3, 0), stage = 2 })
	end
	ball(b, v(0, 4.8, 0), v(1.5, 1.5, 1.5), rgb(255, 120, 150), { tag = "sway", pivot = v(0, 3, 0), stage = 3 })
	ball(b, v(0, 5.4, 0), v(0.8, 0.8, 0.8), rgb(255, 226, 110), { tag = "sway", pivot = v(0, 3, 0), stage = 3 })
end)

creature("puddlop", function(b)
	local blue, belly = rgb(72, 164, 240), rgb(176, 232, 255)
	ball(b, v(0, 1.3, 0.1), v(4, 2.4, 3.2), blue)
	ball(b, v(0, 0.95, -0.4), v(3.4, 1.6, 2.7), belly)
	ball(b, v(0, 1.35, -1.25), v(2.9, 1.5, 1), INK, { keep = true })
	ball(b, v(0, 1, -1.5), v(2, 0.7, 0.8), rgb(255, 110, 140), { keep = true })
	pair(b, "ball", v(1.1, 2.6, -0.4), v(1.3, 1.3, 1.3), blue)
	eyes(b, v(1.1, 2.75, -0.95), 0.9)
	pair(b, "ball", v(1.8, 0.35, 0.9), v(1.2, 0.6, 1.7), blue, { tag = "leg", pivot = v(1.6, 0.7, 0.9) })
	pair(b, "ball", v(1.3, 0.25, -1.2), v(0.9, 0.4, 0.9), blue)
	for i = -1, 1 do
		ball(b, v(i * 0.7, 2.7 + (if i == 0 then 0.4 else 0), 1), v(0.5, 1.4, 0.9), rgb(120, 220, 255), { rot = v(20, 0, -i * 16), stage = 2, tag = "tail", pivot = v(0, 2, 0.8) })
	end
	ball(b, v(0, 3.7, 0.2), v(0.7, 1.1, 0.7), rgb(200, 244, 255), { stage = 3, tag = "orbit", glow = true })
	ball(b, v(1.9, 3.1, 0.2), v(0.5, 0.8, 0.5), rgb(200, 244, 255), { stage = 3, tag = "orbit", glow = true })
	ball(b, v(-1.9, 3.1, 0.2), v(0.5, 0.8, 0.5), rgb(200, 244, 255), { stage = 3, tag = "orbit", glow = true })
end)

creature("nutterfly", function(b)
	local nut, cap, wing = rgb(222, 160, 92), rgb(140, 88, 58), rgb(255, 176, 74)
	ball(b, v(0, 1.4, 0), v(1.9, 2.5, 1.9), nut)
	ball(b, v(0, 2.3, 0), v(2.3, 1.2, 2.3), cap)
	cyl(b, v(0, 3, 0), 0.3, 0.7, cap)
	eyes(b, v(0.45, 1.6, -0.85), 0.72)
	ball(b, v(0, 1, -0.92), v(0.4, 0.3, 0.2), INK, { keep = true })
	pair(b, "ball", v(1.9, 2, 0.4), v(2.6, 2, 0.22), wing, { rot = v(0, 0, 24), tag = "wing", pivot = v(0.7, 1.6, 0.4) })
	pair(b, "ball", v(1.6, 0.8, 0.4), v(1.7, 1.4, 0.22), rgb(255, 120, 104), { rot = v(0, 0, -22), tag = "wing", pivot = v(0.7, 1.3, 0.4) })
	pair(b, "ball", v(2.1, 2.1, 0.28), v(0.9, 0.8, 0.22), rgb(255, 240, 200), { tag = "wing", pivot = v(0.7, 1.6, 0.4) })
	pair(b, "cyl", v(0.5, 3.3, -0.4), v(0.12, 1.2, 0.12), INK, { rot = v(-14, 0, -24), tag = "ear", pivot = v(0.3, 2.8, -0.3), stage = 2 })
	pair(b, "ball", v(0.75, 3.9, -0.55), v(0.4, 0.4, 0.4), wing, { tag = "ear", pivot = v(0.3, 2.8, -0.3), stage = 2 })
	-- Fully evolved, it is a pilot.
	pair(b, "cyl", v(0.45, 2.35, -1), v(0.85, 0.3, 0.85), rgb(120, 220, 255), { rot = v(90, 0, 0), stage = 3, keep = true })
	ball(b, v(0, 0.55, 0), v(2.1, 0.6, 2.1), rgb(230, 70, 70), { stage = 3 })
	box(b, v(0.6, 0.3, 1.3), v(0.6, 0.2, 1.8), rgb(230, 70, 70), { stage = 3, tag = "tail", pivot = v(0.4, 0.5, 0.8) })
end)

creature("snorkle", function(b)
	local skin, cap = rgb(255, 214, 170), rgb(232, 84, 96)
	ball(b, v(0, 0.55, -0.2), v(1.9, 1.1, 4.6), skin)
	ball(b, v(0, 1.4, -1.9), v(1.6, 1.8, 1.5), skin)
	cyl(b, v(0, 1.5, 0.5), 1.8, 1.4, rgb(255, 244, 226))
	ball(b, v(0, 2.7, 0.5), v(4.2, 2.6, 4.2), cap)
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi
		ball(b, v(math.cos(a) * 1.4, 3.35, 0.5 + math.sin(a) * 1.4), v(0.8, 0.5, 0.8), WHITE)
	end
	-- Asleep, always.
	pair(b, "box", v(0.4, 1.6, -2.62), v(0.55, 0.12, 0.14), INK, { rot = v(0, 0, -10), keep = true })
	blush(b, v(0.62, 1.25, -2.45), 0.45)
	pair(b, "cyl", v(0.4, 2.6, -2), v(0.2, 0.9, 0.2), skin, { rot = v(0, 0, -14), tag = "ear", pivot = v(0.4, 2.2, -2) })
	pair(b, "ball", v(0.5, 3.1, -2), v(0.45, 0.45, 0.45), skin, { tag = "ear", pivot = v(0.4, 2.2, -2) })
	ball(b, v(0.5, 1.3, -2.8), v(0.7, 0.7, 0.7), rgb(190, 236, 255), { clear = 0.4, stage = 2, keep = true })
	ball(b, v(1.3, 3.9, 1.2), v(1.7, 1.3, 1.7), rgb(255, 150, 90), { stage = 2 })
	ball(b, v(0, 2, -2.1), v(1.9, 1, 1.6), rgb(90, 110, 220), { stage = 3 })
	ball(b, v(0.8, 2.9, -1.6), v(0.8, 1.6, 0.8), rgb(90, 110, 220), { rot = v(-20, 0, -40), stage = 3 })
	ball(b, v(1.5, 3.1, -1.4), v(0.6, 0.6, 0.6), WHITE, { stage = 3 })
end)

creature("zoomling", function(b)
	local hot, light = rgb(255, 92, 92), rgb(255, 216, 100)
	ball(b, v(0, 1.4, 0), v(1.9, 1.8, 3.6), hot, { rot = v(8, 0, 0) })
	ball(b, v(0, 1.2, -0.9), v(1.6, 1.2, 2), light)
	eyes(b, v(0.5, 1.9, -1.4), 0.85)
	pair(b, "box", v(0.55, 2.45, -1.5), v(0.8, 0.18, 0.2), INK, { rot = v(0, 0, -22), keep = true })
	for i = 0, 2 do
		ball(b, v(0, 2.1 + i * 0.12, 0.7 + i * 0.85), v(0.35, 1.3 - i * 0.2, 1.2), light, { rot = v(48, 0, 0), tag = "tail", pivot = v(0, 1.6, 0.6) })
	end
	pair(b, "ball", v(0.7, 0.4, -0.8), v(0.55, 0.8, 0.9), hot, { tag = "leg", pivot = v(0.7, 1, -0.7) })
	pair(b, "ball", v(0.7, 0.4, 0.9), v(0.55, 0.8, 0.9), hot, { tag = "legB", pivot = v(0.7, 1, 0.8) })
	pair(b, "ball", v(1.2, 1.7, 0.7), v(1.4, 0.25, 0.9), light, { rot = v(0, -34, 14), stage = 2 })
	ball(b, v(0, 1.5, 2.4), v(0.9, 0.9, 1.8), rgb(120, 230, 255), { glow = true, stage = 3, tag = "tail", pivot = v(0, 1.4, 1.6) })
	pair(b, "ball", v(0.8, 1.2, 2.1), v(0.5, 0.5, 1.3), rgb(120, 230, 255), { glow = true, stage = 3 })
end)

creature("cloudcat", function(b)
	local fluff, shade = rgb(250, 250, 255), rgb(206, 220, 250)
	ball(b, v(0, 1.4, 0.4), v(3, 2.1, 2.8), fluff)
	ball(b, v(-1.1, 1.1, 0.7), v(1.9, 1.6, 1.9), shade)
	ball(b, v(1.1, 1.1, 0.6), v(1.9, 1.6, 1.9), shade)
	ball(b, v(0, 1, 1.4), v(2.2, 1.6, 1.8), fluff)
	ball(b, v(0, 2.3, -0.9), v(2.3, 2, 1.9), fluff)
	pair(b, "ball", v(0.75, 3.3, -0.8), v(0.8, 1.2, 0.5), fluff, { rot = v(0, 0, -16), tag = "ear", pivot = v(0.7, 2.9, -0.8) })
	pair(b, "ball", v(0.75, 3.25, -1), v(0.42, 0.75, 0.3), rgb(255, 170, 200), { rot = v(0, 0, -16), tag = "ear", pivot = v(0.7, 2.9, -0.8) })
	eyes(b, v(0.52, 2.4, -1.72), 0.66, rgb(70, 110, 220))
	ball(b, v(0, 2, -1.88), v(0.26, 0.18, 0.16), rgb(255, 130, 160), { keep = true })
	for i = 0, 3 do
		ball(b, v(math.sin(i * 0.8) * 0.4, 1.8 + i * 0.6, 2.2 + i * 0.3), v(0.95, 0.95, 0.95), if i % 2 == 0 then fluff else shade, { tag = "tail", pivot = v(0, 1.5, 1.9) })
	end
	pair(b, "ball", v(1.9, 1.7, 0.3), v(1.7, 1.4, 1.6), fluff, { stage = 2 })
	ball(b, v(0, 0.5, 0.5), v(3.4, 0.9, 2.4), rgb(140, 156, 214), { stage = 3 })
	pair(b, "box", v(0.8, -0.1, 0.4), v(0.35, 1.3, 0.25), GOLD, { rot = v(0, 0, 24), glow = true, stage = 3 })
end)

creature("toucanoe", function(b)
	local navy, canoe = rgb(52, 60, 118), rgb(255, 146, 54)
	ball(b, v(0, 1.8, 0.3), v(2.2, 2.7, 2.2), navy)
	ball(b, v(0, 1.8, -0.4), v(1.7, 2, 1.4), WHITE)
	-- The beak is the canoe.
	ball(b, v(0, 2.7, -2.2), v(1.2, 0.95, 3.8), canoe, { rot = v(4, 0, 0), tag = "head", pivot = v(0, 2.7, -0.4) })
	ball(b, v(0, 3, -2.2), v(0.85, 0.6, 3), rgb(140, 78, 44), { rot = v(4, 0, 0), tag = "head", pivot = v(0, 2.7, -0.4) })
	ball(b, v(0, 2.95, -4), v(0.7, 0.9, 0.7), rgb(236, 70, 84), { tag = "head", pivot = v(0, 2.7, -0.4) })
	eyes(b, v(0.75, 3, -0.5), 0.72)
	pair(b, "ball", v(1.25, 1.8, 0.5), v(0.5, 1.9, 1.4), rgb(84, 96, 178), { rot = v(12, 0, 10), tag = "wing", pivot = v(1, 2.5, 0.4) })
	ball(b, v(0, 1.3, 1.7), v(1, 0.4, 1.7), rgb(236, 70, 84), { rot = v(-22, 0, 0), tag = "tail", pivot = v(0, 1.5, 1.2) })
	pair(b, "ball", v(0.55, 0.22, -0.2), v(0.7, 0.4, 1.1), canoe, { tag = "leg", pivot = v(0.55, 0.8, 0) })
	for i = -1, 1 do
		ball(b, v(i * 0.35, 3.9, 0.3), v(0.3, 1.2, 0.5), rgb(84, 214, 180), { rot = v(20, 0, -i * 24), stage = 2, tag = "sway", pivot = v(0, 3.3, 0.3) })
	end
	cyl(b, v(1.4, 3.1, -2.4), 0.14, 3.4, rgb(140, 88, 58), { rot = v(0, 0, 40), stage = 3, tag = "head", pivot = v(0, 2.7, -0.4) })
	box(b, v(2.6, 1.8, -2.4), v(0.7, 1.1, 0.14), rgb(140, 88, 58), { rot = v(0, 0, 40), stage = 3, tag = "head", pivot = v(0, 2.7, -0.4) })
	cyl(b, v(0, 4.3, -2.2), 0.14, 2, rgb(140, 88, 58), { stage = 3, tag = "head", pivot = v(0, 2.7, -0.4) })
	box(b, v(0.6, 4.8, -2.2), v(1.2, 0.8, 0.12), rgb(84, 214, 180), { stage = 3, tag = "head", pivot = v(0, 2.7, -0.4) })
end)

creature("twigglet", function(b)
	local bark, leaf = rgb(166, 118, 76), rgb(126, 210, 92)
	cyl(b, v(0, 4.4, 0), 0.7, 3, bark, { rot = v(4, 0, 0) })
	ball(b, v(0, 5.7, -0.1), v(1.3, 1.1, 1.2), bark)
	eyes(b, v(0.42, 5.8, -0.6), 0.72)
	pair(b, "cyl", v(0.9, 1.6, -0.5), v(0.26, 3.6, 0.26), bark, { rot = v(8, 0, 26), tag = "leg", pivot = v(0.2, 3.2, -0.2) })
	pair(b, "cyl", v(0.9, 1.6, 0.7), v(0.26, 3.6, 0.26), bark, { rot = v(-14, 0, 26), tag = "legB", pivot = v(0.2, 3.2, 0.2) })
	pair(b, "cyl", v(0.9, 4.9, -0.3), v(0.2, 1.8, 0.2), bark, { rot = v(0, 0, -52), tag = "arm", pivot = v(0.2, 4.5, -0.2) })
	pair(b, "ball", v(1.7, 5.5, -0.3), v(0.9, 0.35, 0.6), leaf, { rot = v(0, 0, 30), tag = "arm", pivot = v(0.2, 4.5, -0.2) })
	ball(b, v(0.2, 6.6, 0), v(0.4, 1, 0.7), leaf, { rot = v(0, 0, -24), tag = "sway", pivot = v(0, 6.1, 0) })
	ball(b, v(-0.5, 6.5, 0.1), v(0.35, 0.9, 0.6), leaf, { rot = v(0, 0, 38), stage = 2, tag = "sway", pivot = v(0, 6.1, 0) })
	pair(b, "ball", v(0.6, 3.6, 0.3), v(0.9, 0.3, 0.6), leaf, { stage = 2, rot = v(0, 0, 24) })
	ball(b, v(0, 7.3, 0), v(3, 1.8, 2.8), rgb(92, 186, 84), { stage = 3, tag = "sway", pivot = v(0, 6.1, 0) })
	pair(b, "ball", v(0.8, 7.5, -1), v(0.5, 0.5, 0.5), rgb(255, 110, 120), { stage = 3, tag = "sway", pivot = v(0, 6.1, 0) })
end)

creature("bongopher", function(b)
	local fur, skin = rgb(186, 122, 74), rgb(255, 226, 180)
	ball(b, v(0, 1.9, 0.3), v(2.7, 3, 2.4), fur)
	-- The belly is a drum.
	cyl(b, v(0, 1.6, -0.75), 2.2, 0.9, rgb(214, 64, 82), { rot = v(90, 0, 0) })
	cyl(b, v(0, 1.6, -1.22), 1.9, 0.14, skin, { rot = v(90, 0, 0) })
	cyl(b, v(0, 1.6, -1.12), 2.36, 0.2, GOLD, { rot = v(90, 0, 0) })
	eyes(b, v(0.5, 3, -0.85), 0.72)
	ball(b, v(0, 2.72, -1.15), v(0.5, 0.36, 0.36), INK, { keep = true })
	pair(b, "box", v(0.13, 2.4, -1.2), v(0.24, 0.42, 0.12), WHITE, { keep = true })
	pair(b, "ball", v(1, 3.5, 0.3), v(0.75, 0.75, 0.4), fur, { tag = "ear", pivot = v(0.9, 3.2, 0.3) })
	pair(b, "ball", v(1.45, 1.9, -0.8), v(0.65, 0.65, 1.7), fur, { rot = v(0, 24, 0), tag = "drum", pivot = v(1.3, 2.2, 0) })
	pair(b, "ball", v(0.75, 0.3, -0.4), v(0.9, 0.6, 1.4), fur, { tag = "leg", pivot = v(0.75, 0.7, 0) })
	ball(b, v(0, 0.9, 1.7), v(0.7, 0.7, 1.4), fur, { rot = v(24, 0, 0), tag = "tail", pivot = v(0, 0.9, 1.1) })
	pair(b, "cyl", v(1.9, 0.75, 0.2), v(1.2, 1.4, 1.2), rgb(84, 176, 220), { stage = 2 })
	pair(b, "cyl", v(1.9, 1.5, 0.2), v(1.1, 0.14, 1.1), skin, { stage = 2 })
	pair(b, "cyl", v(1.9, 3.1, 0.7), v(1.9, 0.12, 1.9), GOLD, { rot = v(0, 0, 14), stage = 3, tag = "ear", pivot = v(1.9, 2.4, 0.7) })
	pair(b, "cyl", v(1.9, 2, 0.7), v(0.14, 2.2, 0.14), INK, { stage = 3 })
end)

creature("moonmoth", function(b)
	local night, pale, glow = rgb(92, 84, 178), rgb(214, 214, 255), rgb(255, 246, 180)
	ball(b, v(0, 1.8, 0), v(1.4, 1.4, 2.6), pale)
	ball(b, v(0, 2.2, -1.1), v(1.6, 1.5, 1.4), night)
	eyes(b, v(0.42, 2.3, -1.7), 0.72)
	pair(b, "ball", v(2.3, 2.6, 0), v(3.4, 0.22, 2.5), night, { rot = v(0, -18, 14), tag = "wing", pivot = v(0.5, 2, 0) })
	pair(b, "ball", v(1.7, 1.8, 1.4), v(2, 0.2, 2), rgb(134, 118, 224), { rot = v(0, -40, 8), tag = "wing", pivot = v(0.5, 2, 0) })
	-- A crescent on each wing.
	pair(b, "ball", v(2.6, 2.84, -0.1), v(1.2, 0.2, 1.2), glow, { rot = v(0, 0, 14), tag = "wing", pivot = v(0.5, 2, 0), glow = true })
	pair(b, "ball", v(2.9, 2.96, -0.1), v(0.9, 0.2, 0.9), night, { rot = v(0, 0, 14), tag = "wing", pivot = v(0.5, 2, 0) })
	pair(b, "ball", v(0.6, 3.4, -1.5), v(0.3, 1.4, 0.7), glow, { rot = v(-24, 0, -26), tag = "ear", pivot = v(0.4, 2.8, -1.2), glow = true })
	ball(b, v(0, 1.6, 1.5), v(1, 1, 1.2), glow, { glow = true })
	pair(b, "ball", v(0.9, 0.9, 2.4), v(0.5, 0.18, 2.6), night, { rot = v(20, 14, 0), stage = 2, tag = "tail", pivot = v(0.4, 1.6, 1.4) })
	ball(b, v(0, 4.4, 0.4), v(1.4, 1.4, 1.4), glow, { stage = 3, glow = true, tag = "orbit" })
	for i = 1, 3 do
		local a = i / 3 * 2 * math.pi
		ball(b, v(math.cos(a) * 2.4, 3.8, math.sin(a) * 2.4), v(0.35, 0.35, 0.35), WHITE, { stage = 3, glow = true, tag = "orbit" })
	end
end)

creature("glitchpup", function(b)
	local cyan, pink, dark = rgb(70, 230, 240), rgb(255, 80, 190), rgb(44, 40, 86)
	box(b, v(0, 1.6, 0.4), v(1.8, 1.6, 2.6), cyan)
	box(b, v(0.5, 1.9, 0.9), v(1.1, 0.7, 1.1), pink, { tag = "glitch" })
	box(b, v(0, 2.6, -1.3), v(2.1, 1.8, 1.7), cyan)
	box(b, v(0, 2.65, -2.17), v(1.8, 1.2, 0.1), dark, { keep = true })
	-- Pixel face.
	pair(b, "box", v(0.45, 2.85, -2.26), v(0.42, 0.55, 0.08), rgb(180, 255, 180), { glow = true, keep = true })
	for i = -1, 1 do
		box(b, v(i * 0.24, 2.25 + math.abs(i) * 0.12, -2.26), v(0.2, 0.14, 0.08), rgb(180, 255, 180), { glow = true, keep = true })
	end
	pair(b, "box", v(1.05, 3.5, -1.2), v(0.6, 1.2, 0.6), pink, { tag = "ear", pivot = v(0.9, 3, -1.2) })
	pair(b, "box", v(0.6, 0.45, -0.5), v(0.55, 0.9, 0.55), dark, { tag = "leg", pivot = v(0.6, 0.9, -0.5) })
	pair(b, "box", v(0.6, 0.45, 1.3), v(0.55, 0.9, 0.55), dark, { tag = "legB", pivot = v(0.6, 0.9, 1.3) })
	for i = 0, 2 do
		box(b, v(0, 2.2 + i * 0.6, 1.9 + i * 0.35), v(0.6 - i * 0.12, 0.6, 0.6 - i * 0.12), if i % 2 == 0 then pink else cyan, { tag = "tail", pivot = v(0, 2, 1.7) })
	end
	box(b, v(-1.4, 2.2, 0.4), v(0.6, 0.6, 0.6), pink, { tag = "glitch", stage = 2 })
	box(b, v(1.5, 3.2, 0.2), v(0.45, 0.45, 0.45), cyan, { tag = "glitch", stage = 2 })
	pair(b, "box", v(1.9, 2.4, -0.8), v(1.3, 1.2, 1.2), cyan, { stage = 3 })
	pair(b, "box", v(1.9, 2.45, -1.44), v(1, 0.7, 0.1), dark, { stage = 3, keep = true })
	pair(b, "box", v(1.9, 2.5, -1.52), v(0.6, 0.2, 0.08), rgb(255, 120, 120), { stage = 3, glow = true, keep = true })
end)

creature("pangolump", function(b)
	local scale, light, belly = rgb(208, 142, 84), rgb(236, 184, 116), rgb(255, 222, 186)
	ball(b, v(0, 1.7, 0.2), v(3.2, 3.2, 3.2), belly)
	-- Overlapping plates over the back.
	for row = 0, 3 do
		for i = -1, 1 do
			local a = row * 0.62 - 0.55
			ball(b, v(i * 1.05, 1.7 + math.cos(a) * 1.35, 0.3 + math.sin(a) * 1.45), v(1.5, 0.7, 1.5), if (row + i) % 2 == 0 then scale else light, { rot = v(math.deg(a), 0, -i * 34) })
		end
	end
	ball(b, v(0, 1.5, -1.6), v(1.3, 1.2, 1.5), light)
	ball(b, v(0, 1.3, -2.4), v(0.6, 0.5, 0.8), belly)
	ball(b, v(0, 1.4, -2.8), v(0.3, 0.26, 0.24), INK, { keep = true })
	eyes(b, v(0.45, 1.85, -2), 0.52)
	pair(b, "ball", v(1, 0.4, -0.8), v(0.8, 0.8, 0.9), scale)
	pair(b, "ball", v(1, 0.4, 1), v(0.9, 0.8, 1), scale)
	for i = 0, 2 do
		ball(b, v(0, 0.8 - i * 0.12, 2 + i * 0.75), v(1.2 - i * 0.28, 0.7, 1.2), if i % 2 == 0 then scale else light)
	end
	for i = 0, 2 do
		box(b, v(0, 3.2 - i * 0.45, -0.1 + i * 0.95), v(0.5, 0.9, 0.5), rgb(255, 120, 90), { rot = v(20 + i * 30, 45, 0), stage = 2 })
	end
	pair(b, "box", v(1.5, 2.6, 0.4), v(0.5, 1.1, 0.5), rgb(120, 224, 255), { rot = v(10, 20, -46), stage = 3, glow = true })
	pair(b, "box", v(1.6, 1.8, 1.3), v(0.5, 1, 0.5), rgb(120, 224, 255), { rot = v(40, 20, -64), stage = 3, glow = true })
end)

creature("mangobo", function(b)
	local mango, blushy, leaf = rgb(255, 178, 58), rgb(255, 104, 84), rgb(96, 190, 88)
	ball(b, v(0, 2.3, 0), v(3, 3.4, 2.8), mango)
	ball(b, v(0.7, 2.9, 0.2), v(2, 2.2, 2.4), blushy)
	ball(b, v(0, 2.5, -1.05), v(2, 1.8, 0.9), rgb(255, 232, 186))
	eyes(b, v(0.42, 2.85, -1.42), 0.6)
	ball(b, v(0, 2.2, -1.5), v(0.4, 0.2, 0.2), INK, { keep = true })
	smile(b, v(0, 1.85, -1.42), 0.8)
	-- Very long hugging arms.
	pair(b, "ball", v(2, 2, -0.2), v(0.9, 3.4, 0.9), mango, { rot = v(0, 0, 22), tag = "arm", pivot = v(1.3, 3.2, 0) })
	pair(b, "ball", v(2.7, 0.55, -0.3), v(1.2, 1.1, 1.2), blushy, { tag = "arm", pivot = v(1.3, 3.2, 0) })
	pair(b, "ball", v(0.8, 0.35, -0.1), v(1, 0.7, 1.4), blushy, { tag = "leg", pivot = v(0.8, 0.9, 0) })
	cyl(b, v(0, 4.2, 0), 0.3, 0.7, rgb(130, 90, 56))
	ball(b, v(0.8, 4.6, 0), v(1.7, 0.25, 0.9), leaf, { rot = v(0, 0, 18), tag = "sway", pivot = v(0, 4.4, 0) })
	ball(b, v(-0.7, 4.6, 0.2), v(1.4, 0.25, 0.8), leaf, { rot = v(0, 30, -22), tag = "sway", pivot = v(0, 4.4, 0), stage = 2 })
	ball(b, v(0, 3.5, 0.9), v(2.7, 1.7, 1.7), blushy, { stage = 2 })
	pair(b, "ball", v(1.5, 3.6, 0), v(1.7, 1.4, 1.7), leaf, { stage = 3 })
	ball(b, v(0, 1.4, -1.35), v(1, 0.9, 0.4), GOLD, { stage = 3, glow = true })
end)

creature("orchidrake", function(b)
	local petal, stem, throat = rgb(226, 110, 220), rgb(96, 190, 130), rgb(255, 226, 120)
	ball(b, v(0, 1.9, 0.5), v(1.8, 1.8, 2.8), stem)
	for i = 0, 4 do
		ball(b, v(0, 1.7 - i * 0.14, 2.1 + i * 0.7), v(1.1 - i * 0.18, 1 - i * 0.16, 1.1), stem, { tag = "tail", pivot = v(0, 1.8, 1.6) })
	end
	ball(b, v(0, 1.3, 5.2), v(1.3, 0.4, 1.3), petal, { tag = "tail", pivot = v(0, 1.8, 1.6) })
	ball(b, v(0, 2.7, -0.6), v(0.9, 1.7, 0.9), stem, { rot = v(-24, 0, 0) })
	-- Petal frill around the head.
	for i = 0, 6 do
		local a = i / 7 * 2 * math.pi + math.pi / 2
		ball(b, v(math.cos(a) * 1.3, 3.6 + math.sin(a) * 1.3, -0.9), v(1.3, 0.35, 1.5), petal, { rot = v(0, 0, math.deg(a)), tag = "sway", pivot = v(0, 3.6, -0.9) })
	end
	ball(b, v(0, 3.6, -1.4), v(1.7, 1.5, 1.7), stem)
	ball(b, v(0, 3.3, -2.3), v(1.1, 0.8, 1.1), throat)
	pair(b, "ball", v(0.22, 3.45, -2.8), v(0.16, 0.16, 0.16), INK, { keep = true })
	eyes(b, v(0.58, 4, -1.95), 0.66)
	pair(b, "ball", v(2, 3, 0.7), v(2.8, 0.25, 1.7), petal, { rot = v(0, -20, 28), tag = "wing", pivot = v(0.7, 2.4, 0.5) })
	pair(b, "ball", v(0.7, 0.8, -0.3), v(0.6, 1.1, 0.7), stem, { tag = "leg", pivot = v(0.7, 1.4, 0) })
	pair(b, "ball", v(0.7, 0.8, 1.4), v(0.6, 1.1, 0.7), stem, { tag = "legB", pivot = v(0.7, 1.4, 1.2) })
	pair(b, "ball", v(1.8, 2.2, 1.7), v(2, 0.25, 1.4), rgb(255, 160, 220), { rot = v(0, -40, 10), tag = "wing", pivot = v(0.7, 2.2, 1), stage = 2 })
	pair(b, "ball", v(0.55, 5, -0.9), v(0.35, 1.7, 0.35), throat, { rot = v(20, 0, -16), stage = 3, glow = true })
	for i = 0, 2 do
		ball(b, v(0, 3.1 - i * 0.1, 0.4 + i * 0.95), v(0.5, 0.9, 0.7), throat, { rot = v(28, 0, 0), stage = 3, glow = true })
	end
end)

creature("jellyphant", function(b)
	local jelly, deep = rgb(255, 128, 190), rgb(206, 74, 160)
	ball(b, v(0, 2.7, 0.7), v(4.2, 3.6, 4.4), jelly, { clear = 0.15 })
	ball(b, v(0, 3.3, -1.9), v(2.9, 2.8, 2.5), jelly, { clear = 0.1 })
	pair(b, "ball", v(2.1, 3.5, -1.5), v(2.4, 2.6, 0.45), deep, { rot = v(0, 28, 0), tag = "flap", pivot = v(1.1, 3.6, -1.5) })
	for i = 0, 4 do
		ball(b, v(0, 2.7 - i * 0.5, -3.2 - i * 0.22), v(1 - i * 0.1, 0.9, 1 - i * 0.1), if i % 2 == 0 then jelly else deep, { tag = "trunk", pivot = v(0, 3, -3) })
	end
	eyes(b, v(0.78, 3.7, -2.95), 0.72)
	pair(b, "cyl", v(1.2, 0.8, -0.6), v(1.3, 1.6, 1.3), deep, { tag = "leg", pivot = v(1.2, 1.6, -0.6) })
	pair(b, "cyl", v(1.2, 0.8, 2), v(1.3, 1.6, 1.3), deep, { tag = "legB", pivot = v(1.2, 1.6, 2) })
	ball(b, v(-1, 4, 0), v(1, 0.6, 0.7), rgb(255, 220, 240))
	ball(b, v(0, 2.6, 3.1), v(0.4, 0.4, 1.2), deep, { rot = v(-30, 0, 0), tag = "tail", pivot = v(0, 2.8, 2.7) })
	pair(b, "ball", v(0.8, 2.2, -3.3), v(0.4, 0.4, 1.6), rgb(255, 248, 226), { rot = v(24, 0, 0), stage = 2 })
	ball(b, v(0, 4.5, 0.7), v(2.9, 0.7, 2.9), rgb(120, 224, 255), { stage = 2 })
	cyl(b, v(0, 4.9, 0.7), 1.7, 0.5, GOLD, { stage = 3 })
	ball(b, v(0, 5.8, 0.7), v(1.8, 1.6, 1.8), rgb(140, 110, 255), { stage = 3 })
	ball(b, v(0, 6.8, 0.7), v(0.5, 0.5, 0.5), GOLD, { stage = 3, glow = true })
end)

creature("kingslime", function(b)
	local slime, deep, robe = rgb(86, 212, 190), rgb(44, 156, 156), rgb(210, 52, 92)
	ball(b, v(0, 2.6, 0), v(6.6, 5, 6.2), slime, { clear = 0.12 })
	ball(b, v(0, 0.9, 0), v(7.6, 2, 7.2), deep, { clear = 0.1 })
	ball(b, v(-1.7, 4.1, -1.2), v(1.4, 0.8, 0.9), rgb(222, 255, 246))
	eyes(b, v(1.15, 3.1, -2.72), 1.35)
	-- A magnificent moustache.
	pair(b, "ball", v(0.75, 2.1, -3.05), v(1.7, 0.6, 0.5), rgb(255, 246, 230), { rot = v(0, 0, 14), keep = true })
	smile(b, v(0, 1.6, -3.1), 1.1)
	crown(b, 5.2, 1.35, GOLD, 1)
	ball(b, v(0, 2.2, 1.6), v(6.4, 4.2, 4.6), robe, { stage = 2 })
	for i = -3, 3 do
		local a = i / 3 * 1.35
		ball(b, v(math.sin(a) * 3.5, 0.55, 0.4 + math.cos(a) * 3.5), v(1.3, 0.9, 1.1), WHITE, { stage = 2 })
	end
	pair(b, "ball", v(3.6, 2.1, -1), v(1.5, 1.5, 1.5), slime, { stage = 3 })
	cyl(b, v(3.9, 3.4, -1.3), 0.3, 4.4, GOLD, { stage = 3 })
	ball(b, v(3.9, 5.9, -1.3), v(1.2, 1.2, 1.2), rgb(255, 90, 140), { stage = 3, glow = true })
end)

creature("slothunder", function(b)
	local fur, face, bolt = rgb(112, 116, 168), rgb(240, 226, 206), rgb(255, 226, 74)
	ball(b, v(0, 2.1, 0.3), v(3.4, 3.6, 3), fur)
	ball(b, v(0, 3.9, -0.4), v(2.7, 2.3, 2.3), fur)
	ball(b, v(0, 3.8, -1.2), v(2.1, 1.7, 1), face)
	-- Sleepy eye patches.
	pair(b, "ball", v(0.6, 3.95, -1.6), v(0.9, 0.6, 0.4), rgb(80, 70, 110), { rot = v(0, 0, 24) })
	pair(b, "ball", v(0.5, 3.95, -1.78), v(0.4, 0.34, 0.2), WHITE, { keep = true })
	pair(b, "ball", v(0.5, 3.92, -1.86), v(0.24, 0.22, 0.16), INK, { keep = true })
	ball(b, v(0, 3.65, -1.75), v(0.42, 0.28, 0.24), INK, { keep = true })
	smile(b, v(0, 3.25, -1.62), 0.7)
	pair(b, "ball", v(2, 2, -0.6), v(1, 3, 1.1), fur, { rot = v(24, 0, 24), tag = "arm", pivot = v(1.4, 3, 0) })
	for i = -1, 1 do
		pair(b, "ball", v(2.6 + i * 0.28, 0.55, -1.35), v(0.22, 0.9, 0.3), face, { rot = v(-20, 0, 0), tag = "arm", pivot = v(1.4, 3, 0) })
	end
	pair(b, "ball", v(1, 0.4, -0.5), v(1.2, 0.8, 1.9), fur, { tag = "leg", pivot = v(1, 0.9, 0) })
	-- Lightning down the back.
	box(b, v(0.3, 4.6, 1.2), v(0.5, 1.6, 0.4), bolt, { rot = v(-30, 0, 24), glow = true })
	box(b, v(-0.2, 3.5, 1.9), v(0.5, 1.6, 0.4), bolt, { rot = v(-10, 0, -28), glow = true })
	pair(b, "box", v(1.2, 5.3, -0.3), v(0.4, 1.4, 0.4), bolt, { rot = v(0, 0, -28), glow = true, stage = 2 })
	ball(b, v(0, 6.6, 0.2), v(3.6, 1.2, 2.7), rgb(90, 94, 150), { stage = 3, tag = "float" })
	pair(b, "ball", v(1.2, 6.9, 0.2), v(1.9, 1.3, 1.9), rgb(120, 126, 184), { stage = 3, tag = "float" })
	box(b, v(-2.9, 2.3, -1.6), v(1.4, 1.2, 1), rgb(200, 206, 226), { stage = 3, tag = "armL", pivot = v(-1.4, 3, 0) })
	cyl(b, v(-2.9, 0.9, -1.6), 0.4, 1.8, rgb(140, 92, 60), { stage = 3, tag = "armL", pivot = v(-1.4, 3, 0) })
end)

creature("whoopsie", function(b)
	local void, teal, pink = rgb(26, 16, 48), rgb(64, 255, 214), rgb(255, 92, 206)
	ball(b, v(0, 3, 0), v(4, 4, 1), void)
	-- A ragged glowing rim: this is where reality tore.
	for i = 0, 11 do
		local a = i / 12 * 2 * math.pi
		local r = 2.05 + (if i % 2 == 0 then 0.25 else 0)
		box(
			b,
			v(math.cos(a) * r, 3 + math.sin(a) * r, 0),
			v(1.15, 0.45, 0.6),
			if i % 3 == 0 then pink else teal,
			{ rot = v(0, 0, math.deg(a) + 90 + (if i % 2 == 0 then 14 else -14)), glow = true, tag = "rim", pivot = v(0, 3, 0) }
		)
	end
	eyes(b, v(0.75, 3.3, -0.62), 1.25)
	ball(b, v(0, 2.2, -0.6), v(0.7, 0.4, 0.2), pink, { keep = true })
	pair(b, "box", v(0.8, 4.25, -0.7), v(0.9, 0.2, 0.2), teal, { rot = v(0, 0, 20), glow = true, keep = true })
	pair(b, "ball", v(2.9, 2.4, -0.3), v(0.8, 0.8, 0.8), void, { tag = "arm", pivot = v(2.2, 3, 0) })
	ball(b, v(1.7, 5, 0), v(0.5, 0.5, 0.5), rgb(255, 226, 110), { stage = 2, tag = "orbit", glow = true })
	box(b, v(-2.6, 4.2, 0.4), v(0.6, 0.6, 0.6), rgb(120, 220, 110), { stage = 2, tag = "orbit" })
	ball(b, v(0, 5.4, 0.2), v(1.1, 1.1, 1.1), rgb(255, 170, 90), { stage = 3, tag = "orbit" })
	cyl(b, v(0, 5.4, 0.2), 2.1, 0.14, rgb(255, 226, 180), { stage = 3, tag = "orbit", rot = v(18, 0, 14) })
	box(b, v(2.9, 3.4, 1), v(0.8, 0.8, 0.8), rgb(255, 96, 96), { stage = 3, tag = "orbit" })
end)

return shapes
