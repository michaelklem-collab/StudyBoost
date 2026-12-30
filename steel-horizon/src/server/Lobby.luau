--!nonstrict
-- The briefing hall: everyone starts here, on foot. A portal for every game mode stands along the
-- side walls; the RED and the BLUE gate lead into that team. On a lobby server (Matchmaker) the
-- portals lead into the queues and both gates into the fullest one. There are leaderboards, a
-- lounge and a jump course to pass the time. It hangs high above the sea far behind the
-- battlefield, closed on all sides, so it costs nothing while a battle is running.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Modes = require(Shared.Defs.Modes)
local Net = require(Shared.Net)
local Progress = require(Shared.Defs.Progress)
local L = {}
L.onGate = nil -- (player, side)
L.onPortal = nil -- (player, mode)
local rgb = Color3.fromRGB
local AT = CFrame.new(Config.LOBBY)
local hall
local boards = {} :: any -- [side] = TextLabel
local news
local portals, tops = {}, {}
local hub = false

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
	t.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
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

-- something happens to whoever walks into p, at most every so many seconds
local function touched(p, every: number, fn)
	local last = setmetatable({}, { __mode = "k" }) :: any
	p.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if player and player:GetAttribute("Lobby") and os.clock() - (last[player] or -99) > every then
			last[player] = os.clock()
			fn(player)
		end
	end)
end

local W, D, H = 150, 110, 44 -- half width, half depth, height
function L.build(queues: boolean?)
	hub = queues == true
	hall = Instance.new("Model")
	hall.Name = "Lobby"
	hall.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local dark, steel, pale = rgb(56, 70, 116), rgb(116, 148, 214), rgb(226, 232, 244)
	-- shell
	part(Vector3.new(W * 2, 2, D * 2), CFrame.new(0, -1, 0), rgb(150, 166, 200), Enum.Material.SmoothPlastic)
	part(Vector3.new(W * 2, 2, D * 2), CFrame.new(0, H + 1, 0), rgb(74, 92, 150), Enum.Material.SmoothPlastic, { CastShadow = true })
	for _, s in { -1, 1 } do
		part(Vector3.new(2, H, D * 2), CFrame.new(s * (W + 1), H / 2, 0), steel, Enum.Material.SmoothPlastic, { CastShadow = true })
		part(Vector3.new(W * 2, H, 2), CFrame.new(0, H / 2, s * (D + 1)), steel, Enum.Material.SmoothPlastic, { CastShadow = true })
		part(Vector3.new(W * 2, 5, 0.6), CFrame.new(0, 2.5, s * (D - 0.3)), dark)
	end
	-- roof trusses with strip lights between them
	for i = -3, 3 do
		part(Vector3.new(2, 3, D * 2), CFrame.new(i * 46, H - 2, 0), pale)
		if i < 3 then
			local strip = part(Vector3.new(2, 0.6, D * 1.5), CFrame.new(i * 46 + 23, H - 3, 0), rgb(255, 246, 226), Enum.Material.Neon)
			light(strip, rgb(255, 244, 222), 60, 1.7)
		end
	end
	for i = -5, 5 do -- bay markings
		part(Vector3.new(0.7, 0.1, D * 2 - 30), CFrame.new(i * 26, 0.05, 0), rgb(255, 206, 72), Enum.Material.SmoothPlastic, { Transparency = 0.25 })
	end
	-- title wall
	local title = part(Vector3.new(150, 18, 1), CFrame.new(0, 32, -D + 1), dark, Enum.Material.SmoothPlastic)
	sign(title, Enum.NormalId.Back, Config.TITLE, rgb(232, 163, 61), 10)
	local sub = part(Vector3.new(110, 8, 1), CFrame.new(0, 18, -D + 1), dark, Enum.Material.SmoothPlastic)
	sign(sub, Enum.NormalId.Back, if hub then "CHOOSE A GAME MODE AND OFF YOU GO" else "CHOOSE A GAME MODE, THEN A TEAM", rgb(232, 228, 214), 3.6)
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
		local head = part(Vector3.new(50, 9, 1), at * CFrame.new(0, 33, 4.4), rgb(26, 32, 54), Enum.Material.SmoothPlastic)
		sign(head, Enum.NormalId.Back, if hub then "QUICK PLAY" else team.name .. " TEAM", team.color, 5.6)
		local count = part(Vector3.new(40, 6, 1), at * CFrame.new(0, 23.5, 4.4), rgb(26, 32, 54), Enum.Material.SmoothPlastic)
		boards[side] = sign(count, Enum.NormalId.Back, "0 PLAYERS", rgb(232, 228, 214), 3)
		local glow = part(Vector3.new(44, 22, 0.8), at * CFrame.new(0, 11, 1), team.color, Enum.Material.ForceField, { Transparency = 0.2, CanCollide = false })
		light(glow, team.color, 50, 2.4)
		part(Vector3.new(44, 0.12, 34), at * CFrame.new(0, 0.06, 18), team.color, Enum.Material.SmoothPlastic, { Transparency = 0.55, CanCollide = false })
		local touch = part(Vector3.new(44, 22, 5), at * CFrame.new(0, 11, 1), team.color, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false })
		touched(touch, 1.5, function(player)
			L.onGate(player, side)
		end)
		-- a plinth for each side's jet (clients put the machine on it)
		part(Vector3.new(64, 1.2, 70), CFrame.new(s * 50, 0.6, -56), rgb(92, 108, 156))
		part(Vector3.new(64.8, 0.3, 70.8), CFrame.new(s * 50, 0.3, -56), team.color, Enum.Material.Neon)
		local lamp = part(Vector3.new(6, 2, 6), CFrame.new(s * 50, H - 5, -34), rgb(255, 250, 238), Enum.Material.Neon)
		light(lamp, rgb(255, 248, 234), 60, 3)
	end
	for _, s in { -1, 1 } do -- stores along the back wall
		for i = 2, 5 do
			part(Vector3.new(9, 6 + (i % 3) * 2, 8), CFrame.new(s * (66 + i * 14), 3 + (i % 3), D - 8), if i % 2 == 0 then rgb(78, 88, 62) else rgb(104, 92, 66), Enum.Material.WoodPlanks)
		end
	end
	L.portals()
	L.tops()
	L.lounge()
	L.course()
	hall.Parent = workspace
end

-- one doorway for each mode, seven on each side
function L.portals()
	local n = math.ceil(#Modes.ORDER / 2)
	for i, id in Modes.ORDER do
		local s = if i <= n then -1 else 1
		local k = (i - 1) % n
		local at = CFrame.new(s * (W - 5), 0, -58 + k * (142 / (n - 1))) * CFrame.Angles(0, -s * math.pi / 2, 0) -- +Z looks into the hall
		local color = Modes[id].color
		for _, side in { -1, 1 } do
			part(Vector3.new(2, 15, 4), at * CFrame.new(side * 8, 7.5, 0), rgb(38, 44, 62), Enum.Material.SmoothPlastic)
			part(Vector3.new(0.5, 13, 0.5), at * CFrame.new(side * 6.8, 7, 2.1), color, Enum.Material.Neon)
		end
		part(Vector3.new(18, 6.5, 4), at * CFrame.new(0, 17.8, 0), rgb(38, 44, 62), Enum.Material.SmoothPlastic)
		local head = part(Vector3.new(17.4, 5.9, 0.4), at * CFrame.new(0, 17.8, 2.1), color:Lerp(Color3.new(), 0.45), Enum.Material.SmoothPlastic)
		sign(head, Enum.NormalId.Back, string.upper(Modes[id].name), rgb(255, 255, 255), 1.7, { Size = UDim2.fromScale(1, 0.62) })
		portals[id] = sign(head, Enum.NormalId.Back, "", rgb(255, 222, 120), 1.15, { Size = UDim2.fromScale(1, 0.36), Position = UDim2.fromScale(0, 0.6) })
		part(Vector3.new(14, 14, 0.5), at * CFrame.new(0, 7.2, 0), color, Enum.Material.ForceField, { Transparency = 0.1, CanCollide = false })
		part(Vector3.new(15, 0.12, 10), at * CFrame.new(0, 0.07, 6.5), color, Enum.Material.SmoothPlastic, { Transparency = 0.5, CanCollide = false })
		touched(part(Vector3.new(13, 14, 2.4), at * CFrame.new(0, 7, 0), color, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false }), 1.5, function(player)
			L.onPortal(player, id)
		end)
	end
end

-- the best of all servers, on the back wall
function L.tops()
	for i, t in { { "week", "BEST OF THIS WEEK" }, { "kills", "MOST ELIMINATIONS" }, { "xp", "HIGHEST LEVEL" } } do
		local at = CFrame.new((2 - i) * 34, 17, D - 1) * CFrame.Angles(0, math.pi, 0)
		part(Vector3.new(32, 28, 0.8), at, rgb(255, 186, 44), Enum.Material.SmoothPlastic)
		local b = part(Vector3.new(31, 27, 1.1), at, rgb(24, 30, 48), Enum.Material.SmoothPlastic)
		sign(b, Enum.NormalId.Back, t[2], rgb(255, 202, 52), 2, { Size = UDim2.fromScale(1, 0.14) })
		local names = sign(b, Enum.NormalId.Back, "The first names appear soon", rgb(232, 236, 248), 1.55, { Size = UDim2.fromScale(0.66, 0.8), Position = UDim2.fromScale(0.05, 0.16), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = false })
		local values = sign(b, Enum.NormalId.Back, "", rgb(255, 222, 120), 1.55, { Size = UDim2.fromScale(0.95, 0.8), Position = UDim2.fromScale(0, 0.16), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = false })
		tops[t[1]] = { names, values }
	end
end
function L.best(lists)
	for kind, t in tops do
		local a, b = {}, {}
		for i, e in lists[kind] or {} do
			if i <= 10 then
				a[i] = i .. "  " .. e[1]
				b[i] = tostring(if kind == "xp" then "Level " .. Progress.at(e[2]) else e[2])
			end
		end
		if #a > 0 then
			t[1].Text, t[2].Text = table.concat(a, "\n"), table.concat(b, "\n")
		end
	end
end

-- sofas around a low table under a tree of blocks
function L.lounge()
	local at = CFrame.new(0, 0, 76)
	part(Vector3.new(58, 0.3, 34), at * CFrame.new(0, 0.15, 0), rgb(58, 74, 128), Enum.Material.Fabric)
	part(Vector3.new(54, 0.34, 30), at * CFrame.new(0, 0.16, 0), rgb(84, 108, 184), Enum.Material.Fabric)
	for i, q in { { -16, 11, math.pi }, { 0, 11, math.pi }, { 16, 11, math.pi }, { -25, 0, -math.pi / 2 }, { 25, 0, math.pi / 2 } } do
		local s = at * CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, q[3] + math.pi, 0) -- faces the middle
		local color = if i % 2 == 0 then rgb(236, 92, 84) else rgb(255, 186, 52)
		part(Vector3.new(12, 1.6, 4.4), s * CFrame.new(0, 1.1, 0), color, Enum.Material.Fabric)
		part(Vector3.new(12, 3.4, 1.2), s * CFrame.new(0, 3, 2.2), color, Enum.Material.Fabric)
		for _, k in { -1, 1 } do
			part(Vector3.new(1.2, 2.6, 4.6), s * CFrame.new(k * 6.4, 1.7, 0.1), color:Lerp(Color3.new(), 0.2), Enum.Material.Fabric)
			local seat = Instance.new("Seat")
			seat.Anchored, seat.CanTouch, seat.Size, seat.Transparency = true, true, Vector3.new(4.6, 0.4, 3.4), 1
			seat.CFrame = AT * s * CFrame.new(k * 2.8, 2.1, -0.2)
			seat.Parent = hall
		end
	end
	part(Vector3.new(14, 1, 7), at * CFrame.new(0, 1.7, -1), rgb(150, 104, 66), Enum.Material.WoodPlanks)
	part(Vector3.new(10, 1.4, 4), at * CFrame.new(0, 0.9, -1), rgb(110, 74, 48), Enum.Material.WoodPlanks)
	for _, s in { -1, 1 } do -- trees in tubs
		local t = at * CFrame.new(s * 38, 0, 0)
		part(Vector3.new(7, 3, 7), t * CFrame.new(0, 1.5, 0), rgb(214, 220, 232), Enum.Material.SmoothPlastic)
		part(Vector3.new(2, 9, 2), t * CFrame.new(0, 7, 0), rgb(134, 92, 58), Enum.Material.SmoothPlastic)
		for i, q in { { 0, 13, 0, 9 }, { 2, 17, 1, 6 }, { -3, 15, -2, 5 }, { 3, 11, -3, 5 } } do
			part(Vector3.one * q[4], t * CFrame.new(q[1], q[2], q[3]), if i % 2 == 0 then rgb(96, 190, 82) else rgb(74, 164, 70), Enum.Material.SmoothPlastic)
		end
	end
end

-- a way up over blocks, to a golden one under the roof
function L.course()
	local colors = { rgb(255, 92, 92), rgb(255, 168, 48), rgb(255, 222, 66), rgb(98, 206, 104), rgb(74, 172, 255), rgb(170, 110, 255) }
	local at = CFrame.new(-84, 0, 24)
	local last
	for i = 0, 11 do
		local a = i * 0.72
		local size = 7 - i * 0.22
		last = at * CFrame.new(math.cos(a) * 15, 2 + i * 2.6, math.sin(a) * 15)
		part(Vector3.new(size, 1.6, size), last, colors[i % #colors + 1], Enum.Material.SmoothPlastic)
	end
	local top = part(Vector3.new(9, 1.6, 9), at * CFrame.new(0, 33, 0), rgb(255, 202, 52), Enum.Material.Neon, { CanTouch = true })
	light(top, rgb(255, 214, 110), 26, 1.4)
	local post = part(Vector3.new(16, 5, 0.8), at * CFrame.new(0, 3.4, 22), rgb(38, 44, 62), Enum.Material.SmoothPlastic)
	sign(post, Enum.NormalId.Front, "JUMP TO THE TOP", rgb(255, 222, 120), 1.7)
	sign(post, Enum.NormalId.Back, "JUMP TO THE TOP", rgb(255, 222, 120), 1.7)
	touched(top, 8, function(player)
		Net.Event:FireAllClients("Finish", "confetti", top.Position + Vector3.new(0, 4, 0), "Volk")
		Net.Event:FireClient(player, "Toast", "You made it to the top!")
	end)
end

-- the signs: who is where, and what is waiting (match: the folder everybody reads)
function L.text(match, red: number?, blue: number?, line: string?)
	local function set(label, v)
		if label and label.Text ~= v then
			label.Text = v
		end
	end
	local all = 0
	for id, label in portals do
		local n = match:GetAttribute((if hub then "Wait" else "Pick") .. id) or 0
		all += n
		local go = hub and match:GetAttribute("Go" .. id)
		set(label, if n == 0 then "WALK IN" elseif go then string.format("%d WAITING   %d s", n, math.max(0, math.ceil(go - workspace:GetServerTimeNow()))) else n .. (if n == 1 then " VOTE" else " VOTES"))
	end
	if hub then
		local n = #Players:GetPlayers()
		set(news, n .. (if n == 1 then " PLAYER HERE   " else " PLAYERS HERE   ") .. all .. " IN QUEUES")
		set(boards.Volk, "THE FULLEST QUEUE")
		set(boards.Sokol, "THE FULLEST QUEUE")
		return
	end
	for side, n in { Volk = red or 0, Sokol = blue or 0 } do
		set(boards[side], n .. (if n == 1 then " PLAYER" else " PLAYERS"))
	end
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
	hum.UseJumpPower, hum.JumpPower = true, 0.9 * math.sqrt(2 * workspace.Gravity * 7) -- the same height whatever map is loaded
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
