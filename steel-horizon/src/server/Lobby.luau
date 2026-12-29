--!nonstrict
-- The briefing hall: everyone starts here, on foot, and walks through the RED or the BLUE
-- gate (or taps a button) to join that team. It hangs high above the sea far behind the
-- battlefield, closed on all sides, so it costs nothing while a battle is running.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local L = {}
L.onGate = nil -- (player, side)
local rgb = Color3.fromRGB
local AT = CFrame.new(Config.LOBBY)
local hall
local boards = {} -- [side] = TextLabel
local news

local function part(size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanTouch, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, AT * cf, color, material or Enum.Material.Metal
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = hall
	return p
end
local function sign(p, face, text, color, height, props)
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.PixelsPerStud, g.SizingMode = face, 0, 24, Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Text, t.TextColor3 = 1, UDim2.fromScale(1, 1), text, color
	t.FontFace = Font.new("rbxasset://fonts/families/Michroma.json", Enum.FontWeight.Bold)
	t.TextSize, t.TextWrapped = height * 24, true
	for k, v in props or {} do
		t[k] = v
	end
	t.Parent = g
	return t
end
local function light(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = p
end

local W, D, H = 150, 110, 44 -- half width, half depth, height
function L.build()
	hall = Instance.new("Model")
	hall.Name = "Lobby"
	hall.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local dark, steel, pale = rgb(46, 51, 56), rgb(118, 125, 130), rgb(164, 168, 170)
	-- shell
	part(Vector3.new(W * 2, 2, D * 2), CFrame.new(0, -1, 0), rgb(112, 115, 116), Enum.Material.Concrete)
	part(Vector3.new(W * 2, 2, D * 2), CFrame.new(0, H + 1, 0), dark, nil, { CastShadow = true })
	for _, s in { -1, 1 } do
		part(Vector3.new(2, H, D * 2), CFrame.new(s * (W + 1), H / 2, 0), steel, Enum.Material.CorrodedMetal, { CastShadow = true })
		part(Vector3.new(W * 2, H, 2), CFrame.new(0, H / 2, s * (D + 1)), steel, nil, { CastShadow = true })
		part(Vector3.new(W * 2, 5, 0.6), CFrame.new(0, 2.5, s * (D - 0.3)), dark)
	end
	-- roof trusses with strip lights between them
	for i = -3, 3 do
		part(Vector3.new(2, 3, D * 2), CFrame.new(i * 46, H - 2, 0), pale)
		if i < 3 then
			local strip = part(Vector3.new(2, 0.6, D * 1.5), CFrame.new(i * 46 + 23, H - 3, 0), rgb(255, 246, 226), Enum.Material.Neon)
			light(strip, rgb(255, 244, 222), 60, 1.1)
		end
	end
	for i = -5, 5 do -- bay markings
		part(Vector3.new(0.7, 0.1, D * 2 - 30), CFrame.new(i * 26, 0.05, 0), rgb(196, 160, 60), Enum.Material.SmoothPlastic, { Transparency = 0.35 })
	end
	-- title wall
	local title = part(Vector3.new(150, 18, 1), CFrame.new(0, 32, -D + 1), dark, Enum.Material.SmoothPlastic)
	sign(title, Enum.NormalId.Back, Config.TITLE, rgb(232, 163, 61), 10)
	local sub = part(Vector3.new(110, 8, 1), CFrame.new(0, 18, -D + 1), dark, Enum.Material.SmoothPlastic)
	sign(sub, Enum.NormalId.Back, "CHOOSE A GAME MODE, THEN A TEAM", rgb(232, 228, 214), 3.6)
	local board = part(Vector3.new(120, 9, 1), CFrame.new(0, 9, -D + 1), dark, Enum.Material.SmoothPlastic)
	news = sign(board, Enum.NormalId.Back, "", rgb(150, 200, 170), 2.6)
	-- the two gates
	for _, side in { "Volk", "Sokol" } do
		local s = if side == "Volk" then -1 else 1
		local team = Config.TEAMS[side]
		local at = CFrame.new(s * 110, 0, 2 - D) -- +Z looks into the hall, both in view from the start
		for _, k in { -1, 1 } do
			part(Vector3.new(6, 30, 8), at * CFrame.new(k * 26, 15, 0), dark)
			part(Vector3.new(1, 26, 0.6), at * CFrame.new(k * 22.4, 14, 4.2), team.color, Enum.Material.Neon)
		end
		part(Vector3.new(58, 12, 8), at * CFrame.new(0, 33, 0), dark)
		local head = part(Vector3.new(50, 9, 1), at * CFrame.new(0, 33, 4.4), rgb(20, 22, 24), Enum.Material.SmoothPlastic)
		sign(head, Enum.NormalId.Back, team.name .. " TEAM", team.color, 5.6)
		local count = part(Vector3.new(40, 6, 1), at * CFrame.new(0, 23.5, 4.4), rgb(20, 22, 24), Enum.Material.SmoothPlastic)
		boards[side] = sign(count, Enum.NormalId.Back, "0 PLAYERS", rgb(232, 228, 214), 3)
		local glow = part(Vector3.new(44, 22, 0.8), at * CFrame.new(0, 11, 1), team.color, Enum.Material.ForceField, { Transparency = 0.2, CanCollide = false })
		light(glow, team.color, 50, 2.4)
		part(Vector3.new(44, 0.12, 34), at * CFrame.new(0, 0.06, 18), team.color, Enum.Material.SmoothPlastic, { Transparency = 0.55, CanCollide = false })
		local touch = part(Vector3.new(44, 22, 5), at * CFrame.new(0, 11, 1), team.color, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false })
		local last = {}
		touch.Touched:Connect(function(hit)
			local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
			if player and L.onGate and os.clock() - (last[player] or -9) > 1.5 then
				last[player] = os.clock()
				L.onGate(player, side)
			end
		end)
		-- a plinth for each side's jet (clients put the machine on it)
		part(Vector3.new(64, 1.2, 70), CFrame.new(s * 50, 0.6, -56), rgb(74, 80, 85))
		part(Vector3.new(64.8, 0.3, 70.8), CFrame.new(s * 50, 0.3, -56), team.color, Enum.Material.Neon)
		local lamp = part(Vector3.new(6, 2, 6), CFrame.new(s * 50, H - 5, -34), rgb(255, 250, 238), Enum.Material.Neon)
		light(lamp, rgb(255, 248, 234), 60, 3)
	end
	for _, s in { -1, 1 } do -- stores along the back wall
		for i = 0, 5 do
			part(Vector3.new(9, 6 + (i % 3) * 2, 8), CFrame.new(s * (50 + i * 14), 3 + (i % 3), D - 8), if i % 2 == 0 then rgb(78, 88, 62) else rgb(104, 92, 66), Enum.Material.WoodPlanks)
		end
	end
	hall.Parent = workspace
end

function L.text(red: number, blue: number, line: string)
	local function set(label, v)
		if label and label.Text ~= v then
			label.Text = v
		end
	end
	set(boards.Volk, red .. (if red == 1 then " PLAYER" else " PLAYERS"))
	set(boards.Sokol, blue .. (if blue == 1 then " PLAYER" else " PLAYERS"))
	set(news, line)
end

-- puts a player into the hall as themselves
function L.enter(player)
	player:SetAttribute("Lobby", true)
	player.ReplicationFocus = nil
	local cf = AT * CFrame.new(math.random(-24, 24), 4, 34 + math.random(-8, 16)) -- looking at the title wall
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 4)
	end)
	if not player.Parent or not player:GetAttribute("Lobby") then
		return
	end
	player:LoadCharacterAsync()
	local char = player.Character
	local hum = char and char:WaitForChild("Humanoid", 5)
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if not (hum and root) then
		return
	end
	if not player:GetAttribute("Lobby") then
		char:Destroy() -- chose a team while the character was loading
		return
	end
	hum.WalkSpeed = 24
	char:PivotTo(cf)
	hum.Died:Once(function()
		task.wait(3)
		if player.Parent and player:GetAttribute("Lobby") and player.Character == char then
			L.enter(player)
		end
	end)
end

function L.leave(player)
	player:SetAttribute("Lobby", nil)
	local char = player.Character
	player.Character = nil
	if char then
		char:Destroy()
	end
end

return L
