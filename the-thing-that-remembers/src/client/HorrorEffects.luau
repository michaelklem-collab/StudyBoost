--!nonstrict
-- Picture and fright: colours, darkness at the edges, heartbeat, shadows, voices from the pipes.
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage").Shared
local Figure = require(Shared.World.Figure)
local Kit = require(Shared.World.Kit)
local ShopData = require(Shared.ShopData)
local Audio = require(script.Parent.AudioController)
local Camera = require(script.Parent.CameraController)
local Remnant = require(script.Parent.RemnantView)
local U = require(script.Parent.State)
local Ui = require(script.Parent.Ui.Kit)
local H: any = { hunt = false, dark = 0, glitchUntil = 0, warm = false, dawn = false }
local cam = workspace.CurrentCamera
local cc = Instance.new("ColorCorrectionEffect")
cc.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent = 0.35, 24, 1.6, Lighting
local air = Instance.new("Atmosphere")
air.Density, air.Haze, air.Color, air.Decay, air.Parent = 0.32, 1.2, Kit.rgb(0x1a2024), Kit.rgb(0x0c0f12), Lighting

local gui = Ui.screen("Effects", 5)
H.gui = gui
-- darkness at the edges, made of four soft frames
local edges = {}
for i, q in { { UDim2.fromScale(0, 0), UDim2.fromScale(0.28, 1), 0 }, { UDim2.fromScale(0.72, 0), UDim2.fromScale(0.28, 1), 180 }, { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.26), 90 }, { UDim2.fromScale(0, 0.74), UDim2.fromScale(1, 0.26), 270 } } do
	local f = Ui.new("Frame", { Position = q[1], Size = q[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
	edges[i] = Ui.new("UIGradient", { Rotation = q[3], Parent = f })
end
local black = Ui.new("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Parent = gui })
local slits = Ui.new("Frame", { Name = "Locker", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = gui })
for i = 0, 6 do -- looking out through the door of a locker
	Ui.new("Frame", { Position = UDim2.fromScale(0, i * 0.15 - 0.02), Size = UDim2.fromScale(1, 0.105), BackgroundColor3 = Kit.rgb(0x070909), BorderSizePixel = 0, ZIndex = 2, Parent = slits })
end
local lines = {} -- tape noise: thin lines, only for looks that ask for it and for recordings
for i = 1, 7 do
	lines[i] = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Parent = gui })
end
local fadeTo, fadeSpeed, fadeNow = 0, 4, 0
function H.fade(to: number, secs: number)
	fadeTo, fadeSpeed = to, 1 / math.max(0.03, secs)
end
function H.black(v: number)
	fadeTo, fadeNow = v, v
end
function H.glitch(secs: number?)
	H.glitchUntil = os.clock() + (secs or 0.35)
	Audio.play("glitch", nil, 0.7)
end
function H.light(kind: string) -- night, dawn
	H.dawn = kind == "dawn"
	Lighting.ClockTime = if H.dawn then 6.1 else 0.6
	Lighting.Brightness = if H.dawn then 1.3 else 1.2 -- the moon; indoors there is a ceiling
	local a = if H.dawn then Color3.fromRGB(158, 160, 172) else Color3.fromRGB(118, 122, 132)
	Lighting.Ambient, Lighting.OutdoorAmbient = a, a
	air.Density, air.Color, air.Decay = if H.dawn then 0.42 else 0.32, if H.dawn then Kit.rgb(0x9aa6b4) else Kit.rgb(0x1a2024), if H.dawn then Kit.rgb(0x5a6070) else Kit.rgb(0x0c0f12)
end
local beat = 0
function H.update(dt)
	local now = os.clock()
	local reduced = U.prefs.reduced
	-- the look somebody has chosen; it can only take colour away, never add light
	local i = U.data and ShopData.ITEM[U.data.wear.film] or ShopData.ITEM.film_std
	local sat, tint, noise = i.sat or 0, if i.tint then Kit.rgb(i.tint) else Color3.new(1, 1, 1), i.noise or 0
	if U.mode == "menu" or U.mode == "credits" then
		noise = math.max(noise, 0.03)
	end
	if H.vhs then
		sat, noise, tint = sat - 0.55, 0.07, tint:Lerp(Color3.new(0.86, 1, 0.92), 0.7)
	elseif H.warm then
		tint = tint:Lerp(Color3.new(1, 0.9, 0.74), 0.8)
	end
	local near = Remnant.near
	cc.Saturation = math.max(-1, sat - 0.12 - near * 0.4)
	cc.TintColor = tint
	cc.Contrast = near * 0.1
	cc.Brightness = 0
	local g = now < H.glitchUntil
	for k, l in lines do
		local on = (noise > 0 or g) and U.prefs.camera
		l.BackgroundTransparency = if on then 1 - (if g and not reduced then 0.22 else noise) * (0.4 + math.random() * 0.6) else 1
		if on then
			l.Position = UDim2.fromScale(0, (now * (0.05 + k * 0.021) + k * 0.147 + (if g then math.random() * 0.1 else 0)) % 1)
			l.Size = UDim2.new(1, 0, 0, if g then math.random(2, 9) else 1 + k % 3)
		end
	end
	local edge = math.clamp(0.42 + near * 0.35 + (if U.me:GetAttribute("Hidden") then 0.2 else 0), 0, 0.95) * (if H.vhs or U.mode ~= "play" then 1 else 0.85)
	if math.abs((H.edge or 0) - edge) > 0.01 then
		H.edge = edge
		for _, e in edges do
			e.Transparency = NumberSequence.new(1 - edge, 1)
		end
	end
	fadeNow += math.clamp(fadeTo - fadeNow, -dt * fadeSpeed, dt * fadeSpeed)
	black.BackgroundTransparency = 1 - fadeNow
	slits.Visible = U.mode == "play" and U.me:GetAttribute("Hidden") == "locker"
	-- heart and breath
	if U.mode == "play" then
		local breath = U.me:GetAttribute("Breath") or 1
		local fear = math.max(near, if H.hunt then 0.8 else 0, if breath < 0.3 then 0.5 else 0)
		if fear > 0.12 and now > beat then
			beat = now + 1.15 - fear * 0.65
			Audio.play("heart", nil, 0.3 + fear * 0.7)
			task.delay(0.17, Audio.play, "heart", nil, 0.2 + fear * 0.45, 0.9)
		end
		if breath < 0.35 and now > (H.puff or 0) then
			H.puff = now + 1.5
			Audio.play("breath", nil, 0.5, 1.3)
		end
		Audio.loop("chase", if H.hunt then 0.9 else 0)
	else
		Audio.loop("chase", 0)
	end
	Audio.muffle(if U.me:GetAttribute("Hidden") and U.mode == "play" then 0.7 else 0)
end

-- what the director asks for ------------------------------------------------------------------------
local PIPES = { { "NOAH", "I'm the first it learned." }, { "NOAH", "Not that way. No. That way is all right." }, { "NOAH", "He's standing very still today." }, { "NOAH", "Do you still have your name?" } }
local CALLS = { { "SELF", "{name}?" }, { "SELF", "Over here. I found the way out." }, { "HALE", "{name}, is that you?" }, { "CHILD", "Can you come and play?" } }
H.PIPES, H.CALLS = PIPES, CALLS
U.on("pipevoice", function(at)
	local l = PIPES[math.random(1, #PIPES)]
	Audio.speak(l[1], l[2], at, 0.7)
	U.fire("caption", l[1], l[2])
end)
U.on("mimic", function(at)
	local l = CALLS[math.random(1, #CALLS)]
	Audio.speak(l[1], l[2], at, 0.9)
	U.fire("caption", "SELF", l[2])
end)
U.on("shadow", function() -- something crosses the end of the light
	local root = U.root()
	if not root then
		return
	end
	local look = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
	local ray = workspace:Raycast(cam.CFrame.Position, look.Unit * 60)
	local far = (if ray then (ray.Position - cam.CFrame.Position).Magnitude else 60) - 3
	if far < 18 then
		Audio.play("steps", cam.CFrame.Position + look * 10, 0.5)
		return
	end
	local f = Figure.new("remnant", workspace, 1)
	local mid = root.Position * Vector3.new(1, 0, 1) + look.Unit * far
	local side = look.Unit:Cross(Vector3.yAxis)
	local s = if math.random() < 0.5 then 1 else -1
	local t0 = os.clock()
	f:show(0.7)
	while os.clock() - t0 < 0.55 do
		local a = (os.clock() - t0) / 0.55
		local p = mid + side * s * (a * 9 - 4.5)
		f:pose(CFrame.lookAt(p, p + side * s), "stand", Figure.walk(a * 9, 0.6))
		task.wait()
	end
	f:destroy()
end)
U.on("follow", function()
	Camera.follow = os.clock() + 16
end)
U.on("breath", function(at)
	Audio.play("breath", at + Vector3.new(0, 6, 0), 1, 0.8)
	Audio.hush(3)
end)
U.on("visitor", function() -- outside the hiding place
	local r = U.root()
	if not r then
		return
	end
	for i = 5, 1, -1 do
		Audio.play("step", r.Position + r.CFrame.LookVector * (3 + i * 4), 1, 0.55)
		task.wait(0.75)
	end
	Audio.hush(5)
	Audio.play("breath", r.Position + r.CFrame.LookVector * 3, 1, 0.7)
	task.wait(4.5)
	for i = 1, 6 do
		Audio.play("step", r.Position + r.CFrame.LookVector * (2 + i * 4), 0.9, 0.55)
		task.wait(0.7)
	end
end)
U.on("knock", function(at)
	for i = 1, 3 do
		Audio.play("knock", at + Vector3.new(0, 4, 0), 1.2)
		Camera.shake = 0.1
		task.wait(0.35)
		_ = i
	end
	U.fire("toast", "It knows. Get out!")
end)
U.on("screen", function(model, text)
	local s = model and model:FindFirstChild("Screen", true)
	if not s then
		return
	end
	local old = {}
	for _, g in s:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.Enabled = false
			table.insert(old, g)
		end
	end
	local g = Kit.text(s, text, 0xb8e0c4, 0.3, Enum.Font.Code, nil, true)
	Audio.play("static", s.Position, 0.5)
	task.wait(5)
	g.Parent:Destroy()
	for _, q in old do
		q.Enabled = true
	end
end)
U.on("hush", Audio.hush)
U.on("shake", function(v)
	Camera.shake = v
end)
U.on("near", function()
	Audio.hush(4)
end)
U.on("glimpse", function()
	Audio.play("near", nil, 0.9)
end)
U.on("warn", function(at)
	H.hunt = true
	Audio.play("warn", at, 1)
	Camera.shake = 0.12
end)
U.on("search", function(at)
	Audio.play("steps", at, 1)
end)
U.on("calm", function()
	H.hunt = false
end)
U.on("wrong", function()
	H.glitch(0.6)
	Audio.play("wrong", nil, 0.8)
	Camera.shake = 0.1
end)
U.on("answer", function(right)
	if right then
		Audio.play("solved", nil, 0.6)
	end
end)
U.on("loop", function(right)
	H.fade(1, 0.8)
	Audio.play(if right then "door" else "wrong", nil, 0.7)
	task.wait(1.35)
	H.fade(0, 0.6)
end)
return H
