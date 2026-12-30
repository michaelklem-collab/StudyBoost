--!nonstrict
-- Lamps, doors, sounds of places. The server says on or off, open or shut; the movement happens here.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(Shared.World.Kit)
local Audio = require(script.Parent.AudioController)
local Camera = require(script.Parent.CameraController)
local U = require(script.Parent.State)
local W: any = { rooms = {}, doors = {} }
local cam = workspace.CurrentCamera
local RED = Kit.rgb(0xff4a32)

local function room(m)
	if W.rooms[m] then
		return
	end
	local r = { model = m, lamps = {}, level = 1, name = m:GetAttribute("Room"), next = 0 }
	W.rooms[m] = r
	local function add(l)
		if l:IsA("PointLight") and l:GetAttribute("Room") then
			table.insert(r.lamps, { light = l, tube = l.Parent, color = l.Color, power = l:GetAttribute("Power") or l.Brightness, k = 1, t = 0 })
		end
	end
	for _, d in m:GetDescendants() do
		add(d)
	end
	m.DescendantAdded:Connect(add)
end
local function door(m)
	if not W.doors[m] then
		W.doors[m] = { model = m, a = 0 }
	end
end
for tag, f in { Room = room, Door = door } do
	for _, m in CollectionService:GetTagged(tag) do
		f(m)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(f)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
		W.rooms[m], W.doors[m] = nil, nil
	end)
end
function W.where(at: Vector3) -- the room at a point
	for m, r in W.rooms do
		local f = m:FindFirstChild("Floor")
		if f then
			local d = at - f.Position
			if math.abs(d.X) <= f.Size.X / 2 and math.abs(d.Z) <= f.Size.Z / 2 and math.abs(d.Y) < 24 then
				return r
			end
		end
	end
	return nil
end
local AMBIENT = {
	home = { hum = 0.4 }, forest = { rain = 0.8, wind = 0.6 }, yard = { rain = 0.9, wind = 0.6 }, dream = { dream = 0.7 }, black = { dream = 0.5 }, lab = { lab = 0.8, drone = 0.5 }, medical = { hum = 0.6, drone = 0.5 }, archive = { hiss = 0.7, drone = 0.5 }, security = { lab = 0.5, drone = 0.4 }, tunnel = { wind = 0.5, drone = 0.6 },
}
local slow = 0
local function shadows() -- only the nearest lamps throw shadows, far ones are switched off
	local at, list = cam.CFrame.Position, {}
	for _, r in W.rooms do
		for _, l in r.lamps do
			if l.tube.Parent then
				l.far = (l.tube.Position - at).Magnitude
				table.insert(list, l)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	for i, l in list do
		l.near = i <= 26 and l.far < 120
		l.light.Shadows = i <= 6
	end
end
function W.update(dt)
	slow -= dt
	if slow <= 0 then
		slow = 0.4
		shadows()
		if U.mode == "play" then
			local r = W.where(cam.CFrame.Position)
			local f = r and r.model:FindFirstChild("Floor")
			W.here = r
			local style = f and f:GetAttribute("Style")
			if style ~= Camera.style and style then
				Camera.style = style
				Audio.place(AMBIENT[style] or { hum = 0.5, drone = 0.45 })
			end
		end
	end
	local now = os.clock()
	for _, r in W.rooms do
		local lit = r.model:GetAttribute("Lit") or 1
		if lit ~= r.lit then
			r.lit = lit
			for i, l in r.lamps do
				l.t = now + (if lit == 1 then i * 0.35 else 0) -- they come on one by one
			end
		end
		for _, l in r.lamps do
			if not l.near then
				l.light.Enabled = false
				continue
			end
			local want = if lit == 0 then 0 elseif now < l.t and lit == 1 then l.k elseif lit == 3 then 0.62 else 1
			if lit == 2 then
				if now > l.t then -- a tired tube: long steady, then a dip or two
					l.dip = not l.dip
					l.t = now + (if l.dip then 0.09 + math.random() * 0.25 else 0.5 + math.random() * 5)
				end
				want = if l.dip then (if U.prefs.reduced then 0.75 else 0.3) else 0.85
			end
			l.k += (want - l.k) * math.min(1, dt * 22)
			l.light.Enabled = l.k > 0.02
			l.light.Brightness = l.power * l.k
			local c = if lit == 3 then RED else l.color
			l.light.Color = c
			if math.abs((l.shown or -1) - l.k) > 0.04 or l.c ~= c then
				l.shown, l.c = l.k, c
				l.tube.Color = c:Lerp(Color3.new(0.12, 0.13, 0.13), 1 - l.k)
				l.tube.Material = if l.k > 0.15 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
	for _, d in W.doors do
		local m = d.model
		local open = m:GetAttribute("Open") == true
		if d.open == nil then
			d.open, d.a = open, if open then 1 else 0
			d.fresh = true
		end
		if open ~= d.open then
			d.open = open
			local leaf = m:FindFirstChild("Leaf")
			local kind = m:GetAttribute("Kind")
			if leaf then
				Audio.play(if kind == "slide" or kind == "gate" then "slide" elseif kind == "secret" then "stone" else "door", leaf.Position, 0.9)
			end
		end
		local want = if open then 1 else 0
		if d.a ~= want or d.fresh then
			local home, leaf = m:GetAttribute("Home"), m:FindFirstChild("Leaf")
			if home and leaf then
				d.fresh = false
				d.off = d.off or {}
				for _, p in m:GetChildren() do
					if (p.Name == "Leaf" or p.Name == "Bit") and not d.off[p] then
						d.off[p] = home:ToObjectSpace(p.CFrame)
					end
				end
				local kind = m:GetAttribute("Kind")
				local speed = if kind == "secret" then 0.7 elseif kind == "door" then 2.4 else 1.6
				d.a = if d.a < want then math.min(want, d.a + dt * speed) else math.max(want, d.a - dt * speed)
				local e = d.a * d.a * (3 - 2 * d.a)
				local w = leaf.Size.X
				local cf = if kind == "door" then home * CFrame.new(-w / 2, 0, 0) * CFrame.Angles(0, math.rad(98) * e, 0) * CFrame.new(w / 2, 0, 0) else home * CFrame.new(w * 0.96 * e, 0, 0)
				for p, off in d.off do
					p.CFrame = cf * off
				end
			else
				d.a = want
			end
		end
	end
	-- a telephone that wants to be answered
	local ring = U.session:GetAttribute("Ringing")
	if ring and U.mode == "play" and now > (W.rang or 0) then
		W.rang = now + 3.4
		Audio.play("ring", ring, 1)
	end
end
return W
