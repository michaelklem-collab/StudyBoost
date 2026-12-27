--!strict
-- Turns a creature's shape table into parts, and poses them.
--
-- Rigs are drawn by clients only. Parts are anchored, never collide and are never
-- seen by raycasts, so the engine does no physics for creatures at all: the client
-- works out CFrames here and moves everything with one BulkMoveTo.

local Shapes = require(script.Parent.Parent.Config.Shapes)
local Creatures = require(script.Parent.Parent.Config.Creatures)
local Mutations = require(script.Parent.Parent.Config.Mutations)
local Hats = require(script.Parent.Parent.Config.Hats)

local Rig = {}

type Joint = { tag: string, side: number, pivot: Vector3 }

export type Rig = {
	model: Model,
	parts: { BasePart },
	sizes: { Vector3 },
	offsets: { CFrame },
	joints: { Joint? },
	move: string,
	mut: string,
	animSpeed: number,
	scale: number,
	tinted: { boolean },
	meshes: { boolean },
}

local STAGE_SCALE = { 1, 1.14, 1.3 }
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local SMOOTH = Enum.Material.SmoothPlastic

local function tint(color: Color3, mut: string, height: number): Color3
	local h, s, v = color:ToHSV()
	if mut == "neon" then
		return Color3.fromHSV((h + 0.02) % 1, math.min(1, s * 0.6 + 0.4), 1)
	elseif mut == "crystal" then
		return color:Lerp(Color3.fromRGB(172, 238, 255), 0.65)
	elseif mut == "shadow" then
		return Color3.fromHSV(0.74, 0.5, 0.08 + v * 0.16)
	elseif mut == "galaxy" then
		return Color3.fromRGB(48, 28, 120):Lerp(Color3.fromRGB(214, 74, 214), math.clamp(height / 5, 0, 1) * (0.5 + v * 0.5))
	end
	return color
end

local function sparkles(parent: BasePart, texture: string, color: Color3, rate: number, size: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.8
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(0.7, 1.3)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Parent = parent
end

-- Finds the head (the part the eyes are on), then the top of whatever is stacked on it.
local function headOf(specs: { Shapes.PartSpec }, stage: number): Shapes.PartSpec?
	local eye: Vector3? = nil
	for _, spec in specs do
		-- The first pale, paired part of any face is the white of an eye.
		if spec.keep and spec.shape ~= "cyl" and math.abs(spec.pos.X) > 0.1 then
			eye = Vector3.new(0, spec.pos.Y, spec.pos.Z)
			break
		end
	end
	local function broad(spec: Shapes.PartSpec): boolean
		return spec.stage <= stage and not spec.glow and spec.clear < 0.5 and math.min(spec.size.X, spec.size.Z) >= 0.95 and math.abs(spec.pos.X) < 0.3 and spec.pos.Z > -2.6
	end
	local head: Shapes.PartSpec? = nil
	local nearest = math.huge
	for _, spec in specs do
		if broad(spec) then
			local offset = (if eye then eye else Vector3.new(0, 9, 0)) - spec.pos
			local half = spec.size / 2
			local distance = Vector3.new(offset.X / half.X, offset.Y / half.Y, offset.Z / half.Z).Magnitude
			-- Among parts that could be it, the higher one is the head and the lower the body.
			local score = math.max(distance, 1) - spec.pos.Y * 0.06
			if spec.keep or spec.size.Z > spec.size.X * 2.2 then
				score += 1 -- a beak, a mask, a snout or a mouth, not a skull
			end
			if score < nearest then
				nearest = score
				head = spec
			end
		end
	end
	for _ = 1, 3 do
		for _, spec in specs do
			if head and spec ~= head and broad(spec) and not spec.keep then
				local top = head.pos.Y + head.size.Y / 2
				local over = Vector3.new(0, 0, spec.pos.Z - head.pos.Z).Magnitude < head.size.Z * 0.35
				if over and spec.pos.Y + spec.size.Y / 2 > top and spec.pos.Y - spec.size.Y / 2 < top + 0.2 then
					head = spec
				end
			end
		end
	end
	return head
end

-- Puts a hat on. It moves with whatever it sits on.
local function wearing(specs: { Shapes.PartSpec }, hat: { Shapes.PartSpec }, stage: number): { Shapes.PartSpec }
	local seat = headOf(specs, stage)
	if not seat then
		return specs
	end
	local top = seat.pos.Y + seat.size.Y / 2
	local scale = math.clamp((seat.size.X + seat.size.Z) / 5.2, 0.55, 1.25)
	local base = Vector3.new(seat.pos.X, top - 0.16 * scale, seat.pos.Z)
	local all = table.clone(specs)
	for _, piece in hat do
		local copy = table.clone(piece)
		copy.pos = base + piece.pos * scale
		copy.size = piece.size * scale
		copy.tag = seat.tag
		copy.pivot = seat.pivot
		table.insert(all, copy)
	end
	return all
end

export type Look = { mut: string?, stage: number?, scale: number?, silhouette: boolean?, particles: boolean?, hat: string? }

function Rig.build(id: string, look: Look): Rig
	local specs = Shapes[id]
	local hat = if look.hat and not look.silhouette then Hats[look.hat] else nil
	return Rig.fromSpecs(if hat then wearing(specs, hat, look.stage or 1) else specs, Creatures.byId[id].move, id, look)
end

function Rig.fromSpecs(specs: { Shapes.PartSpec }, move: string, name: string, look: Look): Rig
	local mut = look.mut or "none"
	local stage = look.stage or 1
	local mutation = Mutations.byId[mut]
	local rig: Rig = {
		model = Instance.new("Model"),
		parts = {},
		sizes = {},
		offsets = {},
		joints = {},
		tinted = {},
		meshes = {},
		move = move,
		mut = mut,
		animSpeed = if mutation then mutation.animSpeed else 1,
		scale = 1,
	}
	rig.model.Name = name
	local biggest: BasePart? = nil

	for _, spec in specs do
		if spec.stage <= stage then
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Material = if spec.glow then Enum.Material.Neon else SMOOTH
			part.Transparency = spec.clear

			local size = spec.size
			local offset = CFrame.new(spec.pos) * CFrame.Angles(math.rad(spec.rot.X), math.rad(spec.rot.Y), math.rad(spec.rot.Z))
			local meshed = false
			if spec.shape == "ball" then
				if size.X == size.Y and size.Y == size.Z then
					part.Shape = Enum.PartType.Ball
				else
					-- Ball parts are always round, so stretched ones use a mesh.
					local mesh = Instance.new("SpecialMesh")
					mesh.MeshType = Enum.MeshType.Sphere
					mesh.Parent = part
					meshed = true
				end
			elseif spec.shape == "cyl" then
				part.Shape = Enum.PartType.Cylinder
				size = Vector3.new(size.Y, size.X, size.Z)
				offset *= UPRIGHT
			elseif spec.shape == "wedge" then
				part.Shape = Enum.PartType.Wedge
			end
			part.Size = size

			local tinted = mut ~= "none" and not spec.keep
			if look.silhouette then
				part.Color = Color3.fromRGB(30, 20, 56)
				part.Material = SMOOTH
				part.Transparency = 0
			elseif tinted then
				part.Color = tint(spec.color, mut, spec.pos.Y)
				if mut == "neon" and not meshed then
					part.Material = Enum.Material.Neon
				elseif mut == "crystal" then
					part.Material = Enum.Material.Glass
					part.Transparency = math.max(spec.clear, 0.25)
					part.Reflectance = 0.15
				elseif mut == "shadow" and spec.glow then
					part.Color = Color3.fromRGB(170, 90, 255)
				end
			else
				part.Color = spec.color
			end
			part.Parent = rig.model

			local joint: Joint? = nil
			local tag = spec.tag
			if tag then
				local last = string.sub(tag, -1)
				local side = if last == "L" then -1 elseif last == "R" then 1 else 0
				joint = {
					tag = if side == 0 then tag else string.sub(tag, 1, -2),
					side = if side == 0 then 1 else side,
					pivot = spec.pivot or Vector3.zero,
				}
			end

			local index = #rig.parts + 1
			rig.parts[index] = part
			rig.sizes[index] = size
			rig.offsets[index] = offset
			rig.joints[index] = joint
			rig.tinted[index] = tinted
			rig.meshes[index] = meshed
			if not biggest or part.Size.Magnitude > biggest.Size.Magnitude then
				biggest = part
			end
		end
	end

	if biggest then
		rig.model.PrimaryPart = biggest
		biggest.CastShadow = not look.silhouette -- one soft shadow each, so nobody looks pasted on
		if look.particles ~= false and not look.silhouette then
			if mut == "galaxy" then
				sparkles(biggest, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 240, 200), 9, 0.7)
			elseif mut == "crystal" then
				sparkles(biggest, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(200, 246, 255), 4, 0.5)
			elseif mut == "shadow" then
				sparkles(biggest, "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(80, 40, 130), 7, 1.4)
			end
		end
	end
	Rig.setScale(rig, (look.scale or 1) * STAGE_SCALE[stage])
	return rig
end

function Rig.setScale(rig: Rig, scale: number)
	if scale == rig.scale then
		return
	end
	rig.scale = scale
	for i, part in rig.parts do
		part.Size = rig.sizes[i] * scale
	end
end

local sin, cos, abs, floor = math.sin, math.cos, math.abs, math.floor

-- How the whole body moves. `moving` eases from 0 (idle) to 1.
local function body(move: string, t: number, moving: number): CFrame
	if move == "hop" then
		local hop = abs(sin(t * 5)) * (0.25 + 1.6 * moving)
		return CFrame.new(0, hop, 0) * CFrame.Angles(cos(t * 10) * 0.12 * moving, 0, sin(t * 2.5) * 0.05)
	elseif move == "scuttle" then
		return CFrame.new(0, abs(sin(t * 20)) * 0.12 * moving, 0) * CFrame.Angles(0, sin(t * 16) * 0.09 * moving, sin(t * 2) * 0.03)
	elseif move == "waddle" then
		return CFrame.new(0, abs(sin(t * 6)) * 0.3 * moving + sin(t * 2) * 0.05 + 0.05, 0) * CFrame.Angles(0, sin(t * 6) * 0.15 * moving, sin(t * 6) * (0.03 + 0.17 * moving))
	elseif move == "flutter" then
		return CFrame.new(sin(t * 1.7) * 0.4, 2.6 + sin(t * 3.4) * 0.6, 0) * CFrame.Angles(-0.2 * moving, 0, sin(t * 2.3) * 0.12)
	elseif move == "slide" then
		return CFrame.Angles(sin(t * 1.4) * 0.03, sin(t * 2.4) * 0.1 * moving, 0)
	elseif move == "dash" then
		return CFrame.new(0, abs(sin(t * 14)) * 0.3 * moving + 0.05, 0) * CFrame.Angles(-0.16 * moving + sin(t * 26) * 0.02, 0, 0)
	elseif move == "float" then
		return CFrame.new(0, 1 + sin(t * 1.8) * 0.4, 0) * CFrame.Angles(-0.12 * moving, 0, sin(t * 1.3) * 0.08)
	elseif move == "stilt" then
		return CFrame.new(0, abs(sin(t * 5)) * 0.35 * moving, 0) * CFrame.Angles(0, 0, sin(t * 5) * 0.08 * moving + sin(t * 1.5) * 0.04)
	elseif move == "roll" then
		if moving > 0.35 then
			return CFrame.new(0, 1.7, 0) * CFrame.Angles(-(t * 9) % (2 * math.pi), 0, 0) * CFrame.new(0, -1.7, 0)
		end
		return CFrame.Angles(sin(t * 2) * 0.06, 0, 0)
	elseif move == "glitch" then
		-- Snaps between poses instead of easing.
		local step = floor(t * 8)
		local jump = if step % 11 == 0 then 0.8 else 0
		return CFrame.new(sin(step * 12.9) * 0.14 + jump, abs(sin(step * 0.9)) * 0.4 * moving, 0) * CFrame.Angles(0, sin(step * 4.1) * 0.1, 0)
	elseif move == "zap" then
		-- Very slow, then very sudden.
		local beat = (t % 4) / 4
		local shake = if beat > 0.9 then sin(t * 70) * 0.25 else 0
		return CFrame.new(shake, 0, 0) * CFrame.Angles(0, 0, sin(t * 0.9) * 0.08)
	end
	return CFrame.identity
end

local function joint(j: Joint, t: number, moving: number): CFrame
	local tag, side = j.tag, j.side
	local turn: CFrame
	if tag == "wing" then
		turn = CFrame.Angles(0, 0, side * sin(t * 13) * 0.65)
	elseif tag == "leg" then
		turn = CFrame.Angles(side * sin(t * 11) * 0.7 * moving, 0, 0)
	elseif tag == "legB" then
		turn = CFrame.Angles(-side * sin(t * 11) * 0.7 * moving, 0, 0)
	elseif tag == "arm" then
		turn = CFrame.Angles(side * sin(t * 6) * 0.55 * moving + sin(t * 2) * 0.08, 0, 0)
	elseif tag == "drum" then
		turn = CFrame.Angles(math.max(0, sin(t * 7 + side)) * 0.6, 0, 0)
	elseif tag == "ear" then
		turn = CFrame.Angles(0, 0, side * sin(t * 3.1) * 0.13)
	elseif tag == "tail" then
		turn = CFrame.Angles(0, sin(t * 5) * (0.25 + 0.2 * moving), 0)
	elseif tag == "sway" then
		turn = CFrame.Angles(cos(t * 2.1) * 0.06, 0, sin(t * 2.7) * (0.09 + 0.1 * moving))
	elseif tag == "head" then
		turn = CFrame.Angles(sin(t * 2.6) * 0.1, 0, 0)
	elseif tag == "flap" then
		turn = CFrame.Angles(0, side * sin(t * 3.4) * 0.35, 0)
	elseif tag == "trunk" then
		turn = CFrame.Angles(sin(t * 2.2) * 0.22, 0, 0)
	elseif tag == "orbit" then
		turn = CFrame.new(0, sin(t * 2) * 0.2, 0) * CFrame.Angles(0, t * 1.6, 0)
	elseif tag == "rim" then
		turn = CFrame.Angles(0, 0, t * 0.7)
	elseif tag == "float" then
		return CFrame.new(0, sin(t * 1.6) * 0.18, 0)
	elseif tag == "glitch" then
		local step = floor(t * 7)
		return CFrame.new(sin(step * 7.7) * 0.3, sin(step * 3.3) * 0.25, 0)
	else
		return CFrame.identity
	end
	return CFrame.new(j.pivot) * turn * CFrame.new(-j.pivot)
end

-- Adds this rig's parts and CFrames to shared lists, ready for one BulkMoveTo.
function Rig.pose(rig: Rig, base: CFrame, t: number, moving: number, parts: { BasePart }, frames: { CFrame })
	local scale = rig.scale
	t *= rig.animSpeed
	local whole = body(rig.move, t, moving)
	local n = #parts
	for i, part in rig.parts do
		local j = rig.joints[i]
		local at = if j then whole * joint(j, t, moving) * rig.offsets[i] else whole * rig.offsets[i]
		parts[n + i] = part
		frames[n + i] = base * (at.Rotation + at.Position * scale)
	end
	if rig.mut == "rainbow" then
		for i, part in rig.parts do
			if rig.tinted[i] then
				part.Color = Color3.fromHSV((t * 0.22 + rig.offsets[i].Position.Y * 0.09) % 1, 0.72, 1)
			end
		end
	end
end

-- Poses once and sets CFrames directly. For cards and other still pictures.
function Rig.still(rig: Rig, base: CFrame, t: number)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	Rig.pose(rig, base, t, 0, parts, frames)
	for i, part in parts do
		part.CFrame = frames[i]
	end
end

return Rig
