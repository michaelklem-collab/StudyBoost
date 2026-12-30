--!nonstrict
-- People and the Remnant, made of parts on a small skeleton. pose() places everything at once.
local Kit = require(script.Parent.Kit)
local F = {}
local V, C, A, R = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local M = Enum.Material

-- how somebody looks: skin, hair, top, trousers, extra
local LOOK = {
	voss = { skin = 0xb99a82, hair = 0x8c8a86, top = 0xc9c8bd, legs = 0x3a3a3c, coat = true, glasses = true, tie = 0x3d1f1f, thin = true },
	hale = { skin = 0xc6a48c, hair = 0x4a2f22, top = 0xc9c8bd, legs = 0x2f3438, coat = true, long = true },
	reed = { skin = 0xa98468, hair = 0x2a231d, top = 0x27323e, legs = 0x1f252c, badge = 0xb08a2c, beard = true },
	noah = { skin = 0xc4ab98, hair = 0x9a7a4a, top = 0xb4c1bb, legs = 0xb4c1bb, thin = true },
	tech = { skin = 0xb48f76, hair = 0x1f1b18, top = 0xc9c8bd, legs = 0x44474a, coat = true },
	woman = { skin = 0xc7a68e, hair = 0x6b4326, top = 0x6d3f3a, legs = 0x3a3440, long = true },
	child = { skin = 0xccae98, hair = 0xa8834f, top = 0x4d6b7d, legs = 0x4b4334, scale = 0.68 },
	you = { skin = 0xb99880, hair = 0x2c2520, top = 0x4a4f45, legs = 0x2d3036, jacket = true },
}
F.LOOK = LOOK

-- body: { name, parent, joint offset }, filled in by build
local function skeleton(k)
	return {
		{ "torso", nil, C(0, 0, 0) },
		{ "head", "torso", C(0, k.torso, 0) },
		{ "armL", "torso", C(-k.wide, k.torso - 0.15, 0) }, { "foreL", "armL", C(0, -k.arm, 0) },
		{ "armR", "torso", C(k.wide, k.torso - 0.15, 0) }, { "foreR", "armR", C(0, -k.arm, 0) },
		{ "legL", nil, C(-k.hip, 0, 0) }, { "shinL", "legL", C(0, -k.leg, 0) },
		{ "legR", nil, C(k.hip, 0, 0) }, { "shinR", "legR", C(0, -k.leg, 0) },
	}
end
local POSE = {
	stand = { up = 0, armL = { 0.05, 0.08 }, armR = { 0.05, -0.08 }, foreL = { 0.15 }, foreR = { 0.15 } },
	sit = { up = -0.6, armL = { 0.75, 0.12 }, armR = { 0.75, -0.12 }, foreL = { 0.95 }, foreR = { 0.95 }, legL = { 1.5, 0.05 }, legR = { 1.5, -0.05 }, shinL = { -1.5 }, shinR = { -1.5 }, head = { -0.12 } },
	sleep = { flat = true, armL = { 0, 0.16 }, armR = { 0, -0.16 } },
}
local Fig = {}
Fig.__index = Fig

function F.new(kind: string, parent, stage: number?)
	local L = LOOK[kind]
	local k = { torso = 1.95, wide = if L and L.thin then 0.68 else 0.76, arm = 1.05, hip = 0.3, leg = 1.3, up = 2.75 }
	local remnant = kind == "remnant"
	if remnant then
		local near = math.clamp(((stage or 1) - 1) / 3, 0, 1) -- the longer it knows us, the more it looks like one of us
		k = { torso = 3.1 - near * 0.5, wide = 0.72, arm = 2.35 - near * 0.65, hip = 0.32, leg = 2.35 - near * 0.4, up = 4.85 - near * 0.85 }
	end
	local model = Kit.model(parent, "Figure_" .. kind)
	local bones, order = {}, skeleton(k)
	for _, j in order do
		bones[j[1]] = { parent = j[2], off = j[3], rot = C(), parts = {}, cf = C() }
	end
	local self = setmetatable({ model = model, bones = bones, order = order, k = k, kind = kind, scale = L and L.scale or 1, at = C(), poseName = "stand", yaw = 0, eyes = {}, lids = {}, list = {}, cfs = {}, remnant = remnant }, Fig)
	local function add(bone, w, h, d, x, y, z, color, mat, shape, turn)
		local s = self.scale
		local p = Kit.part(model, V(w, h, d) * s, C(), color, mat or M.SmoothPlastic, shape)
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		table.insert(bones[bone].parts, { p, C(x * s, y * s, z * s) * (turn or C()) })
		table.insert(self.list, p)
		return p
	end
	if remnant then
		local B0, B1 = 0x050506, 0x0a0a0c
		add("torso", 1.05, k.torso * 0.62, 0.55, 0, k.torso * 0.66, 0, B0, M.Fabric)
		add("torso", 0.72, k.torso * 0.5, 0.42, 0, k.torso * 0.22, 0, B0, M.Fabric)
		add("torso", 1.5, 0.35, 0.5, 0, k.torso - 0.12, 0, B0, M.Fabric)
		add("torso", 0.26, 0.7, 0.26, 0, k.torso + 0.2, 0, B0)
		self.skull = add("head", 0.74, 1.12, 0.84, 0, 1, 0, B1, nil, "s")
		add("head", 0.52, 0.6, 0.55, 0, 0.66, -0.1, B1, nil, "s")
		local f = add("head", 0.62, 0.9, 0.06, 0, 0.95, -0.42, 0xb99880) -- a human face, for a moment
		f.Transparency = 1
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Transparency, d.Parent = Enum.NormalId.Front, "rbxasset://textures/face.png", 1, f
		self.mask, self.decal = f, d
		for _, s in { "L", "R" } do
			local q = if s == "L" then -1 else 1
			add("arm" .. s, 0.25, k.arm, 0.27, 0, -k.arm / 2, 0, B0, M.Fabric)
			add("fore" .. s, 0.2, k.arm, 0.22, 0, -k.arm / 2, 0, B0, M.Fabric)
			for i = -1, 1 do
				add("fore" .. s, 0.05, 0.75, 0.06, i * 0.08, -k.arm - 0.3, 0, B1, nil, nil, A(0.12, 0, i * 0.08))
			end
			add("leg" .. s, 0.32, k.leg, 0.34, 0, -k.leg / 2, 0, B0, M.Fabric)
			add("shin" .. s, 0.24, k.leg + 0.15, 0.27, 0, -k.leg / 2, 0, B0, M.Fabric)
			_ = q
		end
	else
		local skin, top, legs = L.skin, L.top, L.legs
		add("torso", k.wide * 1.75, 1.25, 0.78, 0, 1.3, 0, top, M.Fabric)
		add("torso", k.wide * 1.6, 0.9, 0.72, 0, 0.4, 0, top, M.Fabric)
		if L.coat then
			add("torso", k.wide * 1.8, 1.1, 0.8, 0, -0.35, 0.03, top, M.Fabric)
			add("torso", 0.34, 1, 0.05, 0, 1.4, -0.4, 0x5d6a72, M.Fabric)
			add("torso", 0.36, 0.12, 0.05, 0.38, 1.2, -0.41, 0x3a4a52)
		elseif L.jacket then
			add("torso", 0.05, 2, 0.05, 0, 1, -0.4, 0x24261f, M.Metal)
			add("torso", 1.1, 0.35, 0.86, 0, 1.85, 0, 0x3a3e35, M.Fabric)
		elseif L.badge then
			add("torso", 0.22, 0.26, 0.05, 0.38, 1.5, -0.41, L.badge, M.Metal)
			add("torso", 1.4, 0.2, 0.8, 0, 0.05, 0, 0x121315, M.Leather)
		end
		if L.tie then
			add("torso", 0.16, 0.9, 0.04, 0, 1.35, -0.43, L.tie, M.Fabric)
		end
		add("torso", 0.34, 0.35, 0.34, 0, 2.02, 0.02, skin)
		add("head", 0.82, 1.02, 0.9, 0, 0.68, 0, skin, nil, "s")
		add("head", 0.6, 0.5, 0.62, 0, 0.42, -0.06, skin, nil, "s")
		add("head", 0.13, 0.24, 0.16, 0, 0.62, -0.46, skin, nil, "s")
		add("head", 0.88, 0.72, 0.92, 0, 0.92, 0.09, L.hair, M.Fabric, "s")
		if L.long then
			add("head", 0.8, 1.1, 0.4, 0, 0.45, 0.32, L.hair, M.Fabric, "s")
		end
		if L.beard then
			add("head", 0.62, 0.4, 0.5, 0, 0.34, -0.13, L.hair, M.Fabric, "s")
		end
		for _, x in { -0.18, 0.18 } do
			table.insert(self.eyes, add("head", 0.13, 0.08, 0.05, x, 0.74, -0.41, 0x17120f, nil, "s"))
			add("head", 0.2, 0.05, 0.06, x, 0.85, -0.41, L.hair, M.Fabric)
			table.insert(self.lids, add("head", 0.17, 0.12, 0.08, x, 0.74, -0.415, skin, nil, "s"))
			if L.glasses then
				local g = add("head", 0.03, 0.26, 0.26, x, 0.73, -0.47, 0xb8c4c4, M.Glass, "c", A(0, R(90), 0))
				g.Transparency = 0.5
				add("head", 0.3, 0.03, 0.03, x, 0.86, -0.47, 0x2a2623)
			end
		end
		add("head", 0.24, 0.045, 0.04, 0, 0.4, -0.38, 0x7a4c42)
		for _, s in { "L", "R" } do
			local fabric = if L.coat or L.jacket or L.badge then top else top
			add("arm" .. s, 0.42, k.arm + 0.15, 0.46, 0, -k.arm / 2 + 0.05, 0, fabric, M.Fabric)
			add("fore" .. s, 0.36, k.arm, 0.38, 0, -k.arm / 2, 0, fabric, M.Fabric)
			add("fore" .. s, 0.26, 0.42, 0.32, 0, -k.arm - 0.15, 0, skin)
			add("leg" .. s, 0.52, k.leg + 0.1, 0.56, 0, -k.leg / 2, 0, legs, M.Fabric)
			add("shin" .. s, 0.42, k.leg, 0.46, 0, -k.leg / 2, 0, legs, M.Fabric)
			add("shin" .. s, 0.44, 0.28, 0.9, 0, -k.leg - 0.02, -0.18, 0x1b1816, M.Leather)
		end
	end
	for _, l in self.lids do
		l.Transparency = 1
	end
	return self
end
-- cf stands on the floor and looks along its -Z. extra: { bone = {pitch, roll, yaw} } on top of the pose
function Fig:pose(cf: CFrame, name: string?, extra)
	self.at = cf
	name = name or self.poseName
	self.poseName = name
	local p, k, s = POSE[name], self.k, self.scale
	local root
	if p.flat then
		root = cf * C(0, 3.35, 0) * A(R(90), 0, 0) * C(0, 0, 0)
	else
		root = cf * C(0, (k.up + p.up * (k.up / 2.75)) * s, 0)
	end
	self.cfs = table.create(#self.list)
	local parts = table.create(#self.list)
	for _, j in self.order do
		local b = self.bones[j[1]]
		local a, e = p[j[1]] or {}, extra and extra[j[1]] or {}
		local base = if b.parent then self.bones[b.parent].cf else root
		b.cf = base * (C(b.off.Position * s)) * A((a[1] or 0) + (e[1] or 0), (a[3] or 0) + (e[3] or 0), (a[2] or 0) + (e[2] or 0))
		for _, q in b.parts do
			table.insert(parts, q[1])
			table.insert(self.cfs, b.cf * q[2])
		end
	end
	workspace:BulkMoveTo(parts, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function F.walk(t: number, big: number?) -- a step of a walk for pose()'s extra
	local w, b = math.sin(t), big or 0.45
	return { legL = { w * b }, legR = { -w * b }, shinL = { -math.max(0, -math.cos(t)) * b * 1.2 }, shinR = { -math.max(0, math.cos(t)) * b * 1.2 }, armL = { -w * b * 0.7 }, armR = { w * b * 0.7 } }
end
function Fig:sleepEyes(shut: boolean)
	for _, l in self.lids do
		l.Transparency = if shut then 0 else 1
	end
end
function Fig:face(on: number) -- the Remnant's borrowed face, 0 to 1
	if self.mask then
		self.mask.Transparency = 1 - on * 0.85
		self.decal.Transparency = 1 - on * 0.9
	end
end
function Fig:black() -- somebody turns out not to be a person
	for _, p in self.list do
		p.Color, p.Material = Kit.rgb(0x050506), M.SmoothPlastic
	end
end
function Fig:show(v: number)
	if self.shown == v then
		return
	end
	self.shown = v
	for _, p in self.list do
		p.LocalTransparencyModifier = 1 - v
	end
	if self.decal then
		self.decal.LocalTransparencyModifier = 1 - v
	end
end
function Fig:destroy()
	self.model:Destroy()
end

-- the player's own avatar with the same handles; falls back to a figure in a jacket
local avatar -- a finished model, loaded once
function F.loadAvatar(player)
	task.spawn(function()
		local ok, m = pcall(function()
			local Players = game:GetService("Players")
			return Players:CreateHumanoidModelFromUserIdAsync(math.max(1, player.UserId))
		end)
		if ok and m and m:FindFirstChild("HumanoidRootPart") then
			avatar = m
		end
	end)
end
local Av = {}
Av.__index = Av
function F.you(parent)
	if not avatar then
		return F.new("you", parent)
	end
	local m = avatar:Clone()
	local root = m.HumanoidRootPart
	root.Anchored = true
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType, h.PlatformStand = Enum.HumanoidDisplayDistanceType.None, true
	end
	local joints = {}
	for _, q in m:GetDescendants() do
		if q:IsA("Motor6D") then
			joints[q.Name] = { q, q.C0 }
		elseif q:IsA("BasePart") then
			q.CanCollide = false
		elseif q:IsA("LuaSourceContainer") then
			q:Destroy()
		end
	end
	m.Parent = parent
	return setmetatable({ model = m, root = root, joints = joints, at = C(), poseName = "stand", up = (h and h.HipHeight or 2) + root.Size.Y / 2, list = {} }, Av)
end
local MAP = { armL = "LeftShoulder", armR = "RightShoulder", foreL = "LeftElbow", foreR = "RightElbow", legL = "LeftHip", legR = "RightHip", shinL = "LeftKnee", shinR = "RightKnee", head = "Neck" }
function Av:pose(cf, name, extra)
	self.at = cf
	name = name or self.poseName
	self.poseName = name
	local p = POSE[name]
	self.root.CFrame = if p.flat then cf * C(0, 3.35, 0) * A(R(90), 0, 0) else cf * C(0, self.up + p.up, 0)
	for bone, j in MAP do
		local q = self.joints[j]
		if q then
			local a, e = p[bone] or {}, extra and extra[bone] or {}
			q[1].C0 = q[2] * A((a[1] or 0) + (e[1] or 0), (a[3] or 0) + (e[3] or 0), (a[2] or 0) + (e[2] or 0))
		end
	end
end
function Av:sleepEyes() end
function Av:face() end
function Av:black()
	for _, p in self.model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = Kit.rgb(0x050506)
		end
	end
end
function Av:show(v)
	for _, p in self.model:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			p.LocalTransparencyModifier = 1 - v
		end
	end
end
function Av:destroy()
	self.model:Destroy()
end
return F
