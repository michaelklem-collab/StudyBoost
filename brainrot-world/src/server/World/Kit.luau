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
-- a leafy tree in three tones: dark underneath, light on top. kind: nil, "fruit" or "candy"
function K.tree(parent: Instance, at: Vector3, s: number, color: Color3, face: boolean?, kind: string?)
	local function b(d, x, y, z, c, o)
		K.part(parent, "ball", V3(d, d * 0.9, d) * s, CF(at + V3(x, y, z) * s), c, o)
	end
	local turn = (at.X * 0.37 + at.Z * 0.61) % 6.28
	local trunk = if kind == "candy" then C.white else C.wood
	K.part(parent, "tube", V3(1.7, 7, 1.7) * s, CF(at + V3(0, 3.2, 0) * s), trunk)
	if kind == "candy" then
		for i = 0, 2 do
			K.part(parent, "tube", V3(1.8, 0.9, 1.8) * s, CF(at + V3(0, 1.4 + i * 1.9, 0) * s) * CFrame.Angles(0.2, 0, 0.2), C.pink, { CanCollide = false })
		end
	else
		K.part(parent, "ball", V3(3.4, 1.6, 3.4) * s, CF(at + V3(0, 0.3, 0) * s), rgb(150, 96, 58), { CanCollide = false })
		K.part(parent, "tube", V3(0.8, 3.4, 0.8) * s, CF(at + V3(0, 5, 0) * s) * CFrame.Angles(0, turn, 0) * CF(1.1 * s, 0, 0) * CFrame.Angles(0, 0, -0.7), trunk, { CanCollide = false })
	end
	local dark, light = color:Lerp(rgb(40, 50, 130), 0.22), color:Lerp(rgb(255, 255, 214), 0.34)
	local soft = { CanCollide = false, CastShadow = false }
	b(8.4, 0, 9, 0, color, { CanCollide = false })
	for i = 0, 2 do
		local a = turn + i * 2.094
		b(5.6, math.cos(a) * 3, 7.6 + i * 0.3, math.sin(a) * 3, dark, { CanCollide = false })
		b(4.8, math.cos(a + 1) * 2.7, 10 + i * 0.4, math.sin(a + 1) * 2.7, color, soft)
	end
	b(5.6, 0.3, 11.8, 0.2, light, soft)
	b(3, -1.6, 13, 0.8, light:Lerp(C.white, 0.3), soft)
	if kind then
		for i = 0, 6 do
			local a = turn + i * 2.4
			local h = 8 + i * 0.75
			local r = 4.6 - math.abs(h - 9.4) * 0.45
			K.part(parent, "ball", V3(1.1, 1.1, 1.1) * s, CF(at + V3(math.cos(a) * r, h, math.sin(a) * r) * s), if kind == "candy" then ({ C.yellow, C.cyan, C.white })[i % 3 + 1] else ({ C.red, C.orange })[i % 2 + 1], { ghost = true, CastShadow = false })
		end
	end
	if face then -- some trees look back at you
		local d = V3(-(at.X % 2400), 0, -at.Z)
		local cf = CFrame.lookAt(at, at + (if d.Magnitude > 1 then d else V3(0, 0, 1))) * CF(0, 9.4 * s, -4.1 * s)
		for x = -1, 1, 2 do
			K.part(parent, "ball", V3(2, 2.3, 0.9) * s, cf * CF(x * 1.3 * s, 0, 0), C.ink, { ghost = true, CastShadow = false })
			K.part(parent, "ball", V3(1.8, 2.1, 0.95) * s, cf * CF(x * 1.3 * s, 0, -0.06 * s), C.white, { ghost = true, CastShadow = false })
			K.part(parent, "ball", V3(1, 1.2, 0.6) * s, cf * CF(x * 1.2 * s, 0, -0.35 * s), C.ink, { ghost = true, CastShadow = false })
			K.part(parent, "ball", V3(0.4, 0.45, 0.3) * s, cf * CF((x * 1.2 + 0.22) * s, 0.3 * s, -0.6 * s), C.white, { ghost = true, CastShadow = false, mat = "Neon" })
			K.part(parent, "ball", V3(1.1, 0.7, 0.4) * s, cf * CF(x * 2.3 * s, -1.4 * s, 0.15 * s), rgb(255, 130, 160), { ghost = true, CastShadow = false })
		end
		K.part(parent, "ball", V3(1.4, 0.8, 0.5) * s, cf * CF(0, -1.6 * s, 0), rgb(120, 40, 60), { ghost = true, CastShadow = false })
	end
end
function K.pine(parent: Instance, at: Vector3, s: number, color: Color3) -- soft layers, like whipped cream
	K.part(parent, "tube", V3(1.5, 4, 1.5) * s, CF(at + V3(0, 1.8, 0) * s), C.wood)
	for i = 0, 4 do
		K.part(parent, "ball", V3(8.6 - i * 1.6, 3.8 - i * 0.25, 8.6 - i * 1.6) * s, CF(at + V3(0, 4.4 + i * 2.35, 0) * s), color:Lerp(if i < 2 then rgb(40, 50, 130) else rgb(255, 255, 214), if i < 2 then 0.2 - i * 0.1 else (i - 1) * 0.1), { CanCollide = false, CastShadow = i < 3 })
	end
	K.part(parent, "ball", V3(1.2, 1.2, 1.2) * s, CF(at + V3(0, 15.8, 0) * s), C.yellow, { mat = "Neon", ghost = true, CastShadow = false })
end
function K.palm(parent: Instance, at: Vector3, s: number, turn: number)
	local cf = CF(at) * CFrame.Angles(0, turn, 0)
	for i = 0, 5 do
		K.part(parent, "tube", V3(1.9 - i * 0.14, 2.9, 1.9 - i * 0.14) * s, cf * CF(i * i * 0.13 * s, (1.2 + i * 2.5) * s, 0) * CFrame.Angles(0, 0, -i * 0.09), if i % 2 == 0 then rgb(198, 140, 88) else rgb(178, 120, 74), { CanCollide = i < 3 })
	end
	local top = cf * CF(3.6 * s, 15.2 * s, 0)
	for i = 0, 6 do
		K.part(parent, "ball", V3(9, 0.7, 2.7) * s, top * CFrame.Angles(0, i * 0.9, 0) * CFrame.Angles(0, 0, -0.42) * CF(4 * s, 0, 0), if i % 2 == 0 then rgb(84, 200, 100) else rgb(126, 224, 110), { ghost = true, CastShadow = i % 2 == 0 })
	end
	for i = 0, 2 do
		K.part(parent, "ball", V3(1.5, 1.5, 1.5) * s, top * CF(math.cos(i * 2.1) * s, -0.9 * s, math.sin(i * 2.1) * s), rgb(130, 84, 54), { ghost = true, CastShadow = false })
	end
end
function K.bush(parent: Instance, at: Vector3, s: number, color: Color3, dots: Color3?)
	for i, q in { { 0, 0.9, 0, 4 }, { 1.7, 0.7, 0.5, 2.9 }, { -1.6, 0.7, -0.4, 3 }, { 0.3, 1.8, -0.3, 2.6 } } do
		K.part(parent, "ball", V3(q[4], q[4] * 0.85, q[4]) * s, CF(at + V3(q[1], q[2], q[3]) * s), color:Lerp(if i == 4 then rgb(255, 255, 214) else rgb(40, 50, 130), if i == 4 then 0.28 else i * 0.05), { ghost = true, CastShadow = i == 1 })
	end
	if dots then
		for i = 0, 5 do
			local a = i * 1.1
			K.part(parent, "ball", V3(0.6, 0.6, 0.6) * s, CF(at + V3(math.cos(a) * 1.9, 1.5 + (i % 3) * 0.5, math.sin(a) * 1.7) * s), dots, { ghost = true, CastShadow = false })
		end
	end
end
-- a strip of flowers in a wooden box
function K.bed(parent: Instance, cf: CFrame, w: number, colors)
	K.part(parent, "box", V3(w, 1.4, 3), cf * CF(0, 0.6, 0), rgb(186, 126, 80))
	K.part(parent, "box", V3(w - 0.6, 0.4, 2.4), cf * CF(0, 1.3, 0), rgb(110, 74, 54), { ghost = true })
	local n = math.floor(w / 1.7)
	for i = 0, n - 1 do
		local at = cf * CF(-w / 2 + 1.2 + i * (w - 2.4) / math.max(1, n - 1), 0, (i % 2 - 0.5) * 1.1)
		K.part(parent, "ball", V3(1.7, 1.3, 1.7), at * CF(0, 1.7, 0), rgb(92, 190, 92), { ghost = true, CastShadow = false })
		K.part(parent, "ball", V3(1.3, 1, 1.3), at * CF(0, 2.5 + i % 3 * 0.25, 0), colors[i % #colors + 1], { ghost = true, CastShadow = false })
		K.part(parent, "ball", V3(0.5, 0.4, 0.5), at * CF(0, 3 + i % 3 * 0.25, 0), C.yellow, { ghost = true, CastShadow = false })
	end
end
function K.balloon(parent: Instance, at: Vector3, s: number, a: Color3, b: Color3) -- the kind that carries a basket
	for i = 0, 7 do -- slices in two colours
		K.part(parent, "ball", V3(20, 24, 9) * s, CF(at) * CFrame.Angles(0, i * math.pi / 8, 0), if i % 2 == 0 then a else b, { ghost = true, CastShadow = false })
	end
	K.part(parent, "tube", V3(5, 3, 5) * s, CF(at + V3(0, -12.4, 0) * s), b, { ghost = true, CastShadow = false })
	K.part(parent, "box", V3(5, 4, 5) * s, CF(at + V3(0, -20, 0) * s), C.wood, { ghost = true, CastShadow = false })
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			K.part(parent, "tube", V3(0.3, 6, 0.3) * s, CF(at + V3(x * 2.2, -16, z * 2.2) * s), C.dark, { ghost = true, CastShadow = false })
		end
	end
end
function K.emitter(parent: Instance, props) -- particles; props as on a ParticleEmitter
	local e = Instance.new("ParticleEmitter") :: any
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	for k, v in props do
		e[k] = v
	end
	e:AddTag("Fancy")
	e.Parent = parent
	return e
end
function K.glow(parent: Instance, color: Color3, range: number, brightness: number?) -- lit by the clients when it gets dark
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Enabled, l.Shadows = color, range, brightness or 1.6, false, false
	l:AddTag("Lamp")
	l.Parent = parent
end
-- a string of little lights hanging between two points
function K.garland(parent: Instance, from: Vector3, to: Vector3, n: number, sag: number)
	for i = 1, n do
		local k = i / (n + 1)
		local p = from:Lerp(to, k) - V3(0, math.sin(k * math.pi) * sag, 0)
		K.part(parent, "ball", V3(1.1, 1.1, 1.1), CF(p), ({ C.yellow, C.pink, C.cyan, C.lime, C.orange })[i % 5 + 1], { mat = "Neon", ghost = true, CastShadow = false })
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
	K.part(parent, "tube", V3(0.8, 11, 0.8), CF(at + V3(0, 5.5, 0)), C.dark)
	K.part(parent, "tube", V3(2.8, 0.9, 2.8), CF(at + V3(0, 0.4, 0)), C.dark)
	K.part(parent, "tube", V3(1.5, 0.6, 1.5), CF(at + V3(0, 3, 0)), C.yellow, { CanCollide = false })
	K.part(parent, "tube", V3(2.6, 0.6, 2.6), CF(at + V3(0, 10.6, 0)), C.dark, { CanCollide = false })
	local b = K.part(parent, "ball", V3(3, 3, 3), CF(at + V3(0, 12.2, 0)), color:Lerp(C.white, 0.35), { mat = "Neon", CanCollide = false, CastShadow = false })
	K.part(parent, "ball", V3(4, 4, 4), CF(at + V3(0, 12.2, 0)), color, { mat = "Glass", Transparency = 0.65, CanCollide = false, CastShadow = false })
	K.part(parent, "tube", V3(3, 0.7, 3), CF(at + V3(0, 14.1, 0)), C.dark, { CanCollide = false })
	K.glow(b, color:Lerp(rgb(255, 230, 180), 0.5), 34)
end
function K.cloud(parent: Instance, at: Vector3, s: number)
	for i, q in { { 0, -0.6, 0, 20, 5 }, { 0, 0.6, 0, 14, 9 }, { 8, -0.5, 1, 10, 6.5 }, { -8, -0.5, 0, 11, 7 }, { 3.5, 3, -1, 9, 7.5 }, { -3.5, 2.6, 0.5, 8, 6.5 } } do
		K.part(parent, "ball", V3(q[4], q[5], q[4] * 0.8) * s, CF(at + V3(q[1], q[2], q[3]) * s), if i == 1 then rgb(214, 226, 255) else C.white, { ghost = true, CastShadow = false })
	end
end

return K
