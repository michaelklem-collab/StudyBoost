--!nonstrict
-- Helpers for building the world: solid, anchored, cartoon coloured.
local K = {}
local rgb = Color3.fromRGB
K.C = {
	grass = rgb(118, 214, 92), grass2 = rgb(96, 194, 82), path = rgb(255, 232, 186), cream = rgb(255, 246, 224),
	pink = rgb(255, 128, 190), purple = rgb(150, 92, 240), blue = rgb(72, 160, 255), cyan = rgb(96, 236, 250),
	yellow = rgb(255, 214, 62), orange = rgb(255, 150, 52), red = rgb(255, 88, 92), lime = rgb(160, 240, 80),
	white = rgb(255, 255, 255), ink = rgb(34, 30, 58), steel = rgb(196, 206, 226), dark = rgb(70, 66, 112), wood = rgb(178, 116, 70), water = rgb(70, 178, 244),
}

function K.folder(name: string, parent: Instance?): Instance
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or workspace
	return f
end
-- shape: "box", "ball", "tube" (standing), "wedge". o: any other property, mat = material name
function K.part(parent: Instance, shape: string, size: Vector3, cf: CFrame, color: Color3, o)
	local p = (Instance.new(if shape == "wedge" then "WedgePart" else "Part") :: any) :: any
	if shape == "tube" then -- size = (diameter, height, diameter)
		p.Shape = Enum.PartType.Cylinder
		size = Vector3.new(size.Y, size.X, size.Z)
		cf *= CFrame.Angles(0, 0, math.pi / 2)
	elseif shape == "ball" then
		if size.X == size.Y and size.Y == size.Z then
			p.Shape = Enum.PartType.Ball
		else
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = Enum.Material.SmoothPlastic
	for k, v in o or {} do
		if k == "mat" then
			p.Material = Enum.Material[v]
		elseif k == "ghost" then -- only for the eye
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		elseif k == "tag" then
			p:AddTag(v)
		else
			p[k] = v
		end
	end
	p.CanTouch = false
	p.Parent = parent
	return p
end
-- a ring of blocks standing upright (or lying, flat = true) round a centre
function K.ring(parent: Instance, at: CFrame, r: number, n: number, thick: Vector3, colors, o, flat: boolean?)
	local out = {}
	local long = 2 * math.pi * r / n * 1.06
	for i = 1, n do
		local a = (i - 0.5) / n * 2 * math.pi
		local cf = if flat then at * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r) else at * CFrame.Angles(0, 0, a) * CFrame.new(0, r, 0)
		table.insert(out, K.part(parent, "box", Vector3.new(long, thick.Y, thick.Z), cf, colors[(i - 1) % #colors + 1], o))
	end
	return out
end
-- writing on the +Z side of a board
function K.sign(parent: Instance, cf: CFrame, w: number, h: number, text: string, size: number, color: Color3, back: Color3?, name: string?)
	local p = K.part(parent, "box", Vector3.new(w, h, 1), cf, back or K.C.ink, { Name = name or "Sign" })
	if back == nil then
		p.Transparency, p.CanCollide, p.CastShadow = 1, false, false
	end
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Text, t.TextColor3 = 1, UDim2.fromScale(1, 1), text, color
	t.FontFace, t.TextSize, t.TextWrapped = Font.new("rbxasset://fonts/families/LuckiestGuy.json"), math.min(size * 24, 100 * 24), false
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = K.C.ink, math.max(3, size * 2.2)
	s.Parent = t
	t.Parent = g
	return p
end
-- letters bigger than a TextLabel allows (100): the label is scaled up
function K.big(parent: Instance, cf: CFrame, w: number, h: number, text: string, size: number, color: Color3, back: Color3?, name: string?)
	local p = K.sign(parent, cf, w, h, text, size, color, back, name)
	local g = p:FindFirstChildOfClass("SurfaceGui")
	g.PixelsPerStud = 100 / size
	g.TextLabel.TextSize = 100
	g.TextLabel.UIStroke.Thickness = 7
	return p
end
function K.prompt(part: BasePart, name: string, object: string, action: string, reach: number, hold: number?)
	local q = Instance.new("ProximityPrompt")
	q.Name, q.ObjectText, q.ActionText = name, object, action
	q.MaxActivationDistance, q.HoldDuration, q.RequiresLineOfSight = reach, hold or 0, false
	q.Parent = part
	return q
end

-- scenery --------------------------------------------------------------------------------------
local V3, CF = Vector3.new, CFrame.new
local C = K.C
function K.tree(parent: Instance, at: Vector3, s: number, color: Color3, face: boolean?)
	local function b(d, x, y, z, c, o)
		K.part(parent, "ball", V3(d, d, d) * s, CF(at + V3(x, y, z) * s), c, o)
	end
	K.part(parent, "tube", V3(1.6, 7, 1.6) * s, CF(at + V3(0, 3.2, 0) * s), C.wood)
	local light = color:Lerp(C.white, 0.18)
	b(8, 0, 9, 0, color, { CanCollide = false })
	b(5.6, 3, 7.6, 1, light, { CanCollide = false, CastShadow = false })
	b(5.4, -2.8, 8, -1, color, { CanCollide = false, CastShadow = false })
	b(5, 0.4, 12, 0, light, { CanCollide = false, CastShadow = false })
	if face then -- some trees look back at you
		local d = V3(-at.X, 0, -at.Z)
		local cf = CFrame.lookAt(at, at + (if d.Magnitude > 1 then d else V3(0, 0, 1))) * CF(0, 9.4 * s, -3.8 * s)
		for x = -1, 1, 2 do
			K.part(parent, "ball", V3(1.7, 2, 0.9) * s, cf * CF(x * 1.2 * s, 0, 0), C.white, { ghost = true })
			K.part(parent, "ball", V3(0.9, 1.1, 0.6) * s, cf * CF(x * 1.1 * s, 0, -0.35 * s), C.ink, { ghost = true })
		end
		K.part(parent, "ball", V3(1.4, 0.8, 0.5) * s, cf * CF(0, -1.6 * s, 0), rgb(120, 40, 60), { ghost = true })
	end
end
-- a flower with a face
function K.flower(parent: Instance, cf: CFrame, s: number, petal: Color3)
	K.part(parent, "tube", V3(0.7, 8, 0.7) * s, cf * CF(0, 4 * s, 0), rgb(70, 170, 80), { CanCollide = false })
	local top = cf * CF(0, 9 * s, 0) * CFrame.Angles(math.rad(-14), 0, 0)
	for i = 1, 7 do
		local a = i / 7 * 2 * math.pi
		K.part(parent, "ball", V3(2.7, 3.4, 0.9) * s, top * CFrame.Angles(0, 0, a) * CF(0, 2.6 * s, 0), petal, { ghost = true, CastShadow = i % 2 == 0 })
	end
	K.part(parent, "ball", V3(3.8, 3.8, 1.8) * s, top, C.yellow, { ghost = true })
	for x = -1, 1, 2 do
		K.part(parent, "ball", V3(0.6, 0.95, 0.4) * s, top * CF(x * 0.7 * s, 0.4 * s, 0.85 * s), C.ink, { ghost = true, CastShadow = false })
	end
	K.part(parent, "ball", V3(1.4, 0.65, 0.4) * s, top * CF(0, -0.75 * s, 0.8 * s), rgb(150, 50, 60), { ghost = true, CastShadow = false })
end
function K.mushroom(parent: Instance, at: Vector3, s: number, cap: Color3, name: string?)
	K.part(parent, "tube", V3(0.34, 0.55, 0.34) * s, CF(at + V3(0, 0.25 * s, 0)), C.cream)
	local top = K.part(parent, "ball", V3(1, 0.5, 1) * s, CF(at + V3(0, 0.55 * s, 0)), cap, { Name = name or "Cap" })
	for i = 0, 4 do
		local a = i * 1.257
		K.part(parent, "ball", V3(0.2, 0.08, 0.2) * s, CF(at + V3(math.cos(a) * 0.29 * s, 0.735 * s, math.sin(a) * 0.29 * s)) * CFrame.Angles(math.sin(a) * 0.45, 0, -math.cos(a) * 0.45), C.white, { ghost = true, CastShadow = false })
	end
	K.part(parent, "ball", V3(0.24, 0.07, 0.24) * s, CF(at + V3(0, 0.79 * s, 0)), C.white, { ghost = true, CastShadow = false })
	return top
end
function K.lamp(parent: Instance, at: Vector3, color: Color3)
	K.part(parent, "tube", V3(0.7, 11, 0.7), CF(at + V3(0, 5.5, 0)), C.dark)
	K.part(parent, "tube", V3(2.4, 0.8, 2.4), CF(at + V3(0, 0.4, 0)), C.dark)
	K.part(parent, "ball", V3(3, 3, 3), CF(at + V3(0, 12, 0)), color, { mat = "Neon", CanCollide = false, CastShadow = false })
end
function K.cloud(parent: Instance, at: Vector3, s: number)
	for _, q in { { 0, 0, 0, 14, 8 }, { 8, -1, 1, 10, 6 }, { -8, -1, 0, 11, 6 }, { 3, 2, -2, 10, 7 } } do
		K.part(parent, "ball", V3(q[4], q[5], q[4] * 0.8) * s, CF(at + V3(q[1], q[2], q[3]) * s), C.white, { ghost = true, CastShadow = false })
	end
end

return K
