--!nonstrict
--!native
-- Heads-up displays. Aircraft get a collimated HUD drawn in world directions; armour gets
-- a gunner's reticle; everyone shares compass, scope, score, feed and warnings.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local WDefs = require(Shared.Defs.Weapons)
local Modes = require(Shared.Defs.Modes)
local Maps = require(Shared.Defs.Maps)
local Gear = require(Shared.Defs.Gear)
local Streaks = require(Shared.Defs.Streaks)
local Progress = require(Shared.Defs.Progress)
local Canvas = require(script.Parent.Canvas)
local Pilot = require(script.Parent.Pilot)
local View = require(script.Parent.View)
local Camera = require(script.Parent.CameraRig)
local Controls = require(script.Parent.Controls)
local Settings = require(script.Parent.Settings)
local Fx = require(script.Parent.Fx)
local Quirks = require(script.Parent.Quirks)
local Audio = require(script.Parent.Audio)
local Wallet = require(script.Parent.Wallet)
local H = {}
local me = Players.LocalPlayer
local match = ReplicatedStorage:WaitForChild("Match")
local rgb = Color3.fromRGB
local clamp, floor, rad, sin, cos, abs, max, min = math.clamp, math.floor, math.rad, math.sin, math.cos, math.abs, math.max, math.min

local GREEN, BONE, AMBER, RED, DIM, INK = rgb(118, 255, 120), rgb(255, 255, 255), rgb(255, 206, 50), rgb(255, 88, 74), rgb(190, 200, 224), rgb(18, 24, 50)
local VOLK, SOKOL = Config.TEAMS.Volk.color, Config.TEAMS.Sokol.color
H.GREEN, H.BONE, H.AMBER, H.RED, H.DIM, H.INK = GREEN, BONE, AMBER, RED, DIM, INK

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = me:WaitForChild("PlayerGui")
local root = Instance.new("Frame")
root.BackgroundTransparency = 1
root.Size = UDim2.fromScale(1, 1)
root.Parent = gui
local scaler = Instance.new("UIScale")
scaler.Parent = root
local G = Canvas.new(root)
local k = 1
local function proj(p: Vector3): (Vector2, boolean)
	local v, front = Camera.project(p)
	return v / k, front
end
H.gui = gui

-- gunner sight mask
local mask = Instance.new("Frame")
mask.BackgroundTransparency = 1
mask.Size = UDim2.fromScale(1, 1)
mask.ZIndex = 0
mask.Visible = false
mask.Parent = root
local maskParts = {}
for i = 1, 4 do
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new()
	f.Parent = mask
	maskParts[i] = f
end
local hurt = Instance.new("Frame")
hurt.BackgroundColor3 = rgb(150, 20, 10)
hurt.BackgroundTransparency = 1
hurt.Size = UDim2.fromScale(1, 1)
hurt.ZIndex = 0
hurt.Parent = gui
local hg = Instance.new("UIGradient")
hg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 0) })
hg.Parent = hurt

local feed, notes, toasts = {}, {}, {}
local hitT, hitKind, hitKill = 0, nil, false
local hurtT, hurtFrom = 0, nil
local launches = {}
local subtitle, subT = nil, 0
H.soldier = nil :: any -- filled by Soldier
H.ping, H.beep, H.pull = 0, 0, 0

local function teamColor(side): Color3
	return if side == "Volk" then VOLK elseif side == "Sokol" then SOKOL elseif side then AMBER else BONE
end
H.teamColor = teamColor
local function relation(side): Color3
	return if side == me:GetAttribute("Side") then rgb(110, 184, 255) else rgb(255, 96, 78)
end

-- events ------------------------------------------------------------------------------
local got = nil :: any -- my last elimination, in big letters
function H.kill(killer, kteam, victim, vteam, weapon, what, head)
	local field = Maps[match:GetAttribute("Map") or ""]
	local note = if what == "Infantry" and field and field.voxel then "" else "  " .. what -- there everybody is on foot
	table.insert(feed, 1, { killer, kteam, victim, vteam, weapon .. (if head then "  HEAD" else ""), note, os.clock() })
	feed[7] = nil
	if killer == me.DisplayName and kteam == me:GetAttribute("Side") and victim ~= killer then
		local n = if got and os.clock() - got.t < 4 then got.n + 1 else 1
		got = { name = victim, head = head, t = os.clock(), n = n, what = what }
		Audio.ui("hit", 0.8, if head then 1.9 else 1.55)
		Audio.ui(if head then "headshot" else "kill", 0.55, 1 + math.min(n - 1, 5) * 0.09)
	end
end
-- teammates on foot, for the maps
local mates, matesAt = {}, 0
function H.friends(): { BasePart }
	if os.clock() > matesAt then
		matesAt = os.clock() + 0.4
		table.clear(mates)
		local side = me:GetAttribute("Side")
		for _, p in Players:GetPlayers() do
			local at = p ~= me and p:GetAttribute("Side") == side and p:GetAttribute("Alive") and p.Character and p.Character.PrimaryPart
			if at then
				table.insert(mates, at)
			end
		end
		for _, m in CollectionService:GetTagged("SoldierBot") do
			if m:GetAttribute("Side") == side and m.PrimaryPart then
				table.insert(mates, m.PrimaryPart)
			end
		end
	end
	return mates
end
function H.points(n: number, why: string)
	table.insert(notes, 1, { n, why, os.clock() })
	notes[5] = nil
	Audio.ui("tick", 0.6, 1.4)
end
function H.toast(s: string)
	table.insert(toasts, 1, { s, os.clock() })
	toasts[3] = nil
end
function H.hit(dmg: number, note, killed: boolean)
	hitT, hitKind, hitKill = os.clock(), note, killed == true
	if dmg > 0 or note then
		Audio.ui("hit", if killed then 0.9 else 0.45, if note == "ricochet" then 0.6 elseif killed then 0.8 elseif note == "head" then 1.7 else 1.2)
	end
end
-- what broke, in words. Own damage reads down the left of the sight, hits you made on the right.
local PARTS = {
	wingL = "LEFT WING DAMAGED", wingR = "RIGHT WING DAMAGED", tail = "TAIL DAMAGED", engine = "ENGINE DAMAGED", rotor = "ROTOR DAMAGED", fuel = "FUEL TANK HIT", pilot = "PILOT WOUNDED",
	gun = "GUN DAMAGED", turret = "TURRET DRIVE DAMAGED", trackL = "LEFT TRACK DAMAGED", trackR = "RIGHT TRACK DAMAGED",
	wingL_off = "LEFT WING TORN OFF", wingR_off = "RIGHT WING TORN OFF", tail_off = "TAIL TORN OFF", engine_off = "ENGINE KNOCKED OUT", rotor_off = "ROTOR DESTROYED", fuel_off = "FUEL TANK RUPTURED", pilot_off = "PILOT KNOCKED OUT",
	gun_off = "GUN DESTROYED", turret_off = "TURRET JAMMED", trackL_off = "LEFT TRACK BROKEN", trackR_off = "RIGHT TRACK BROKEN", ammo_off = "AMMUNITION DETONATED",
	driver = "DRIVER KNOCKED OUT", gunner = "GUNNER KNOCKED OUT", commander = "COMMANDER KNOCKED OUT", loader = "LOADER KNOCKED OUT", engineer = "ENGINEER KNOCKED OUT", hand = "CREWMAN KNOCKED OUT",
	fire = "FIRE", fire_out = "FIRE IS OUT", flooding = "TAKING ON WATER", repaired = "REPAIRS DONE", copilot = "SECOND CREWMAN HAS CONTROL", driver_new = "NEW DRIVER IN PLACE", gunner_new = "NEW GUNNER IN PLACE",
}
local GOOD = { fire_out = true, repaired = true, copilot = true, driver_new = true, gunner_new = true }
local alerts, crits = {}, {}
local function report(into, news)
	for _, n in news do
		if PARTS[n] then
			table.insert(into, 1, { PARTS[n], GOOD[n], os.clock(), string.sub(n, -4) == "_off" or n == "fire" })
		end
	end
	while #into > 6 do
		table.remove(into)
	end
end
function H.broken(news)
	report(alerts, news)
	for _, n in news do
		if not GOOD[n] then
			Audio.ui("stall", 0.35, 0.7)
			break
		end
	end
end
function H.crit(news)
	local out = {}
	for _, n in news do
		if not GOOD[n] then
			table.insert(out, n)
		end
	end
	report(crits, out)
	if #out > 0 then
		Audio.ui("hit", 0.8, 0.7)
	end
end
function H.hurt(frac: number, pos)
	hurtT = max(hurtT, clamp(frac * 3, 0.25, 1))
	hurtFrom = pos
	Fx.shake(nil, clamp(frac * 2.4, 0.08, 0.7))
end
function H.launch(id: number, seeker: string)
	table.insert(launches, { id = id, seeker = seeker, t = os.clock() })
	Audio.ui("rwr_lock", 0.9, 1.4)
end
Controls.on("Toast", H.toast)

local RADIO = {
	start = function(mode, map) return "COMMAND", string.upper(mode) .. " at " .. map .. ". All callsigns, weapons free." end,
	sector_taken = function(side, name) return "COMMAND", if side == me:GetAttribute("Side") then name .. " is ours. Hold it." else "We have lost contact with " .. name .. ". Enemy holds the sector." end,
	sector_lost = function(side, name) return "FORWARD POST", if side == me:GetAttribute("Side") then name .. " is falling. We need support." else "Enemy pushed off " .. name .. ". Move in." end,
	flag_taken = function(side) return "COMMAND", if side == me:GetAttribute("Side") then "They have our flag. Stop the carrier." else "We have their flag. Cover the carrier." end,
	flag_dropped = function(side) return "COMMAND", if side == me:GetAttribute("Side") then "Our flag is on the ground. Bring it back." else "Our carrier is down. Pick the flag up." end,
	flag_returned = function(side) return "COMMAND", if side == me:GetAttribute("Side") then "Our flag is home." else "Their flag is back home." end,
	flag_captured = function(side) return "COMMAND", if side == me:GetAttribute("Side") then "Flag captured. Good work." else "They captured our flag." end,
}
RADIO.hill_moved = function(_, name)
	return "COMMAND", "The hill has moved. Get to " .. name .. "."
end
RADIO.core_attack = function(side, i)
	return "COMMAND", if side == me:GetAttribute("Side") then "Our generator " .. i .. " is under attack. Defend it." else "Their generator " .. i .. " is taking damage. Keep going."
end
RADIO.core_lost = function(side, i)
	return "COMMAND", if side == me:GetAttribute("Side") then "We have lost generator " .. i .. "." else "Generator " .. i .. " destroyed. Good work."
end
function H.say(who: string, what: string)
	subtitle, subT = { who, what }, os.clock()
	if Settings.get("radio") then
		Audio.ui("radio_static", 0.45, 1)
	end
end
function H.radio(key: string, ...)
	local f = RADIO[key]
	if f then
		local who, what = f(...)
		subtitle, subT = { who, what }, os.clock()
		if Settings.get("radio") then
			Audio.ui("radio_static", 0.45, 1)
		end
	end
end

-- shots heard from the other side: { place, when }. They show on the scope for a moment.
H.noise = {} :: { any }
function H.heard(at: Vector3, side: string?)
	if side and side ~= me:GetAttribute("Side") and #H.noise < 24 then
		table.insert(H.noise, { at, os.clock() })
	end
end
-- what the strikes have marked on the ground: {pos, name, side, till}
H.strikes = {}
local level = nil :: any
function H.level(n: number, pay: number, tier: number?, new)
	level = { n = n, pay = pay, tier = tier, new = new or {}, t = os.clock() }
	Audio.ui("rwr_lock", 0.6, 0.8)
	task.delay(0.16, Audio.ui, "rwr_lock", 0.6, 1.0)
	task.delay(0.32, Audio.ui, "rwr_lock", 0.7, 1.35)
end
function H.reward(id: string)
	local d = Streaks.BY[id]
	H.banner = { d.name:upper() .. " READY", (if Settings.touch then "Tap STRIKE" else "Press [" .. Controls.LABEL.Streak .. "]") .. ".  " .. d.text, os.clock() }
	Audio.ui("rwr_search", 0.7, 0.9)
	task.delay(0.14, Audio.ui, "rwr_search", 0.7, 1.4)
end

-- shared pieces ---------------------------------------------------------------------------
local function clock(s: number): string
	s = max(0, floor(s))
	return string.format("%d:%02d", s // 60, s % 60)
end

local zones = {}
function H.zones()
	table.clear(zones)
	for _, z in match:GetChildren() do
		if z:IsA("Configuration") then
			table.insert(zones, z)
		end
	end
	table.sort(zones, function(a, b)
		return (a:GetAttribute("Index") or 0) < (b:GetAttribute("Index") or 0)
	end)
	return zones
end

local function score(W: number)
	local mode = match:GetAttribute("Mode")
	local phase = match:GetAttribute("Phase")
	if phase ~= "Live" or not mode then
		return
	end
	local cx = W / 2
	local free = mode == "FreeRoam"
	local def = Modes.on(mode, match:GetAttribute("Map"), match:GetAttribute("Leg"))
	local left = clock((match:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow())
	if def and def.solo then -- mine, the clock, and whoever leads
		local mine, best = me:GetAttribute("Kills") or 0, match:GetAttribute("TopScore") or 0
		local ahead = match:GetAttribute("TopSide") == me:GetAttribute("Side")
		G:rect(cx - 193, 11, 386, 44, INK)
		G:rect(cx - 190, 14, 140, 38, rgb(70, 96, 178))
		G:rect(cx + 50, 14, 140, 38, if ahead then rgb(38, 158, 98) else rgb(196, 122, 24))
		G:text(cx - 180, 33, "YOU", 15, BONE, 0, Canvas.HEAD)
		G:text(cx - 60, 33, mine .. " / " .. def.target, 20, BONE, 1, Canvas.HEAD)
		G:text(cx, 33, left, 21, BONE, 0.5, Canvas.BOLD)
		G:text(cx + 58, 33, tostring(best), 20, BONE, 0, Canvas.HEAD)
		G:text(cx + 184, 33, if ahead then "YOU LEAD" else string.sub(match:GetAttribute("TopName") or "", 1, 11), 13, BONE, 1, Canvas.BOLD)
	elseif not free then
		local v, s = match:GetAttribute("ScoreVolk") or 0, match:GetAttribute("ScoreSokol") or 0
		-- a fat coloured block for each side with the clock between them
		G:rect(cx - 173, 11, 346, 44, INK)
		G:rect(cx - 170, 14, 120, 38, VOLK)
		G:rect(cx + 50, 14, 120, 38, SOKOL)
		G:text(cx - 160, 34, "RED", 15, BONE, 0, Canvas.HEAD)
		G:text(cx + 160, 34, "BLUE", 15, BONE, 1, Canvas.HEAD)
		G:text(cx - 58, 34, tostring(v), 21, BONE, 1, Canvas.HEAD)
		G:text(cx + 58, 34, tostring(s), 21, BONE, 0, Canvas.HEAD)
		if def and def.legs then -- the clock of this round, and a lamp for every round won
			local wait = (match:GetAttribute("LegEndsAt") or 0) - workspace:GetServerTimeNow()
			G:text(cx, 33, clock(wait), 21, if wait < 10 then AMBER else BONE, 0.5, Canvas.BOLD)
			for i, side in { "Volk", "Sokol" } do
				local won = match:GetAttribute("Wins" .. side) or 0
				for j = 1, def.wins do
					local x = if i == 1 then cx - 178 - (def.wins - j + 1) * 17 else cx + 178 + j * 17
					G:rect(x - 7, 26, 14, 14, INK, 0.2)
					G:rect(x - 5, 28, 10, 10, if j <= won then (if i == 1 then VOLK else SOKOL) else DIM, if j <= won then 0 else 0.7)
				end
			end
			G:text(cx, if #H.zones() > 0 then 104 else 72, string.upper(def.part or ""), 14, AMBER, 0.5, Canvas.HEAD)
		else
			G:text(cx, 33, left, 21, BONE, 0.5, Canvas.BOLD)
			if def and def.lives then
				G:text(cx - 110, 66, "LIVES", 12, DIM, 0.5, Canvas.BOLD)
				G:text(cx + 110, 66, "LIVES", 12, DIM, 0.5, Canvas.BOLD)
			end
		end
	end
	local list = H.zones()
	local n = #list
	for i, z in list do
		local x = cx + (i - (n + 1) / 2) * 40
		local owner = z:GetAttribute("Owner")
		local c = if owner then teamColor(owner) else DIM
		local blink = z:GetAttribute("Contested") and os.clock() % 0.6 < 0.3
		G:diamond(x, 72, 14, 2, if blink then AMBER else c)
		G:text(x, 72, z.Name, 13, if blink then AMBER else c, 0.5, Canvas.BOLD)
		local p = z:GetAttribute("Progress") or 0
		if abs(p) < 0.995 and abs(p) > 0.01 then
			G:rect(x - 13, 91, 26, 3, INK, 0.4)
			G:rect(x - 13, 91, 26 * abs(p), 3, if p > 0 then VOLK else SOKOL)
		end
	end
	if def and def.hill and match:GetAttribute("HillUntil") and not def.legs then
		local wait = (match:GetAttribute("HillUntil") or 0) - workspace:GetServerTimeNow()
		G:text(cx + 24, 72, "MOVES IN " .. clock(wait), 12, if wait < 10 then AMBER else BONE, 0, Canvas.BOLD)
	end
	local cores = match:FindFirstChild("Cores")
	for _, c in if cores then cores:GetChildren() else {} do -- the generators: three bars a side
		local left = c:GetAttribute("Side") == "Volk"
		local x = cx + (if left then -170 + (c:GetAttribute("Index") - 1) * 41 else 50 + (c:GetAttribute("Index") - 1) * 41)
		local h = c:GetAttribute("Health") or 0
		G:rect(x, 60, 38, 7, INK, 0.2)
		G:rect(x, 60, 38 * h, 7, if left then VOLK else SOKOL)
	end
	-- what this is about, for the first quarter of a minute
	local since = workspace:GetServerTimeNow() - ((match:GetAttribute("EndsAt") or 0) - (def and def.time or Config.ROUND_TIME))
	if def and def.goal and not free and since < 16 then
		G:text(cx, 142, string.upper(def.name), 20, AMBER, 0.5, Canvas.HEAD, clamp(since - 15, 0, 1))
		G:text(cx, 164, def.goal, 15, BONE, 0.5, Canvas.BOLD, clamp(since - 15, 0, 1))
	end
	for i, side in { "Volk", "Sokol" } do
		local st = match:GetAttribute("Flag" .. side)
		if st then
			G:text(cx + (if i == 1 then -154 else 154), 62, "FLAG " .. string.upper(st), 11, if st == "home" then DIM else AMBER, if i == 1 then 0 else 1)
		end
	end
end

local function edge(p: Vector2, front: boolean, W: number, HH: number, m: number): (number, number, boolean)
	local x, y = p.X, p.Y
	if not front then
		x, y = W - x, HH + 200
	end
	local off = not front or x < m or x > W - m or y < m or y > HH - m
	return clamp(x, m, W - m), clamp(y, m, HH - m), off
end

local function objectives(W, HH, from: Vector3)
	local near = Modes.on(match:GetAttribute("Mode") or "", match:GetAttribute("Map"))
	near = near and near.arena -- block maps: marks low over the ground, and always there
	for _, z in zones do
		local pos = z:GetAttribute("Position")
		local p, front = proj(pos + Vector3.new(0, if near then 9 else 34, 0))
		local x, y, off = edge(p, front, W, HH, 46)
		local dist = (pos - from).Magnitude
		local owner = z:GetAttribute("Owner")
		local c = if owner then relation(owner) else BONE
		if not off or dist > (if near then 18 else 260) then
			local a = if off then 0.55 else clamp(dist / 9000, 0.05, 0.5)
			G:diamond(x, y, 9, 2, c, a)
			G:text(x, y, z.Name, 11, c, 0.5, Canvas.BOLD, a)
			if not off then
				G:text(x, y + 18, if near then string.format("%d m", dist / 3) else string.format("%.1f km", dist / 1000), 11, c, 0.5, Canvas.MONO, a + 0.1)
			end
		end
	end
	local cores = match:FindFirstChild("Cores")
	for _, c in if cores then cores:GetChildren() else {} do
		local h = c:GetAttribute("Health") or 0
		if h > 0 then
			local pos = c:GetAttribute("Position") + Vector3.new(0, 14, 0)
			local p, front = proj(pos)
			local x, y, off = edge(p, front, W, HH, 46)
			local own = c:GetAttribute("Side") == me:GetAttribute("Side")
			local col = relation(c:GetAttribute("Side"))
			G:bracket(x, y, 11, 2, col, if off then 0.5 else 0.1)
			G:text(x, y, tostring(c:GetAttribute("Index")), 12, col, 0.5, Canvas.BOLD, if off then 0.5 else 0.1)
			if not off then
				G:rect(x - 16, y + 15, 32, 4, INK, 0.3)
				G:rect(x - 16, y + 15, 32 * h, 4, col)
				G:text(x, y + 27, (if own then "DEFEND  " else "DESTROY  ") .. string.format("%d m", (pos - from).Magnitude / 3), 11, col, 0.5, Canvas.BOLD, 0.15)
			end
		end
	end
	for i = #H.strikes, 1, -1 do -- fire missions: keep away from red circles
		local q = H.strikes[i]
		if os.clock() > q.till then
			table.remove(H.strikes, i)
		else
			local p, front = proj(q.pos + Vector3.new(0, 6, 0))
			local x, y, off = edge(p, front, W, HH, 60)
			local col = relation(q.side)
			local near = (q.pos - from).Magnitude < 150
			G:ring(x, y, 15 + sin(os.clock() * 6) * 3, 2.5, col, if off then 0.4 else 0)
			G:line(x - 8, y - 8, x + 8, y + 8, 2, col, if off then 0.4 else 0)
			G:line(x - 8, y + 8, x + 8, y - 8, 2, col, if off then 0.4 else 0)
			if not off then
				G:text(x, y + 30, q.name, 12, col, 0.5, Canvas.BOLD)
			end
			if near and os.clock() % 0.5 < 0.32 then
				G:text(W / 2, HH * 0.3, string.upper(q.name) .. ": GET CLEAR", 22, RED, 0.5, Canvas.HEAD)
			end
		end
	end
	for _, side in { "Volk", "Sokol" } do
		local pos = match:GetAttribute("Flag" .. side .. "Pos")
		if pos and match:GetAttribute("Flag" .. side) then
			local p, front = proj(pos + Vector3.new(0, if near then 9 else 26, 0))
			local x, y = edge(p, front, W, HH, 46)
			local c = relation(side)
			G:line(x - 6, y - 12, x - 6, y + 12, 2, c)
			G:rect(x - 5, y - 12, 16, 10, c)
		end
	end
end

local function contacts(W, HH, own, from: Vector3, air: boolean)
	local side = me:GetAttribute("Side")
	local cam = workspace.CurrentCamera.CFrame
	for v in View.list do
		if v ~= own and v.id ~= 0 and not v.down and (v.model:GetAttribute("Pilot") or 0) ~= 0 then
			local rel = v.pos - from
			local dist = rel.Magnitude
			local friend = v.team == side
			local range = if friend then 6000 elseif air and v.d.air then 5200 * (1 - (v.d.stealth or 0)) elseif air then 2100 else 950
			if dist < range then
				-- line of sight is refreshed a few times a second per contact
				if not friend then
					if os.clock() > (v.seenAt or 0) then
						v.seenAt = os.clock() + 0.35 + math.random() * 0.1
						local rp = H.ray
						rp.FilterDescendantsInstances = { v.model, own and own.model or v.model, me.Character or v.model }
						v.seen = workspace:Raycast(cam.Position, v.pos + Vector3.new(0, 3, 0) - cam.Position, rp) == nil
					end
					if not v.seen then
						continue
					end
				end
				local p, front = proj(v.pos + Vector3.new(0, if v.d.air then 0 else 13, 0))
				if front and p.X > 0 and p.X < W and p.Y > 0 and p.Y < HH then
					local c = if friend then rgb(110, 184, 255) else RED
					local a = if friend then clamp(0.2 + dist / 6000, 0.2, 0.75) else clamp(dist / 9000, 0, 0.4)
					if v.d.air then
						G:bracket(p.X, p.Y, clamp(4200 / max(dist, 1), 8, 40), 1.5, c, a)
					else
						G:line(p.X - 6, p.Y - 5, p.X, p.Y + 3, 2, c, a)
						G:line(p.X + 6, p.Y - 5, p.X, p.Y + 3, 2, c, a)
					end
					local near = Vector2.new(p.X - W / 2, p.Y - HH / 2).Magnitude < 170
					if near or dist < 420 then
						local r = clamp(4200 / max(dist, 1), 8, 40)
						G:text(p.X, p.Y + (if v.d.air then r + 10 else -16), v.d.name, 12, c, 0.5, Canvas.MONO, a)
						if near then
							G:text(p.X, p.Y + (if v.d.air then r + 23 else -29), (v.model:GetAttribute("PilotName") or "") .. "  " .. string.format("%.1f", dist / 1000), 11, c, 0.5, Canvas.MONO, a + 0.12)
						end
					end
				end
			end
		end
	end
end

-- a recon sweep shows every enemy, through walls
local spotted, spotAt = {}, 0
H.spotted = spotted
local function recon(W, HH, from: Vector3)
	local side = me:GetAttribute("Side")
	local left = (match:GetAttribute("Recon" .. tostring(side)) or 0) - workspace:GetServerTimeNow()
	if left <= 0 then
		table.clear(spotted)
		return
	end
	if os.clock() > spotAt then
		spotAt = os.clock() + 0.2
		table.clear(spotted)
		for _, p in Players:GetPlayers() do
			local at = p.Character and p.Character.PrimaryPart
			if at and p:GetAttribute("Side") and p:GetAttribute("Side") ~= side and p:GetAttribute("Alive") and not p:GetAttribute("Vehicle") then
				table.insert(spotted, at)
			end
		end
		for _, m in CollectionService:GetTagged("SoldierBot") do
			if m:GetAttribute("Side") ~= side and m.PrimaryPart then
				table.insert(spotted, m.PrimaryPart)
			end
		end
		for v in View.list do
			if v.id ~= 0 and v.team ~= side and not v.dead and (v.model:GetAttribute("Pilot") or 0) ~= 0 and v.root then
				table.insert(spotted, v.root)
			end
		end
	end
	for _, part in spotted do
		local d = (part.Position - from).Magnitude
		if part.Parent and d < 2600 then
			local p, front = proj(part.Position + Vector3.new(0, 4, 0))
			if front and p.X > 0 and p.X < W and p.Y > 0 and p.Y < HH then
				G:diamond(p.X, p.Y, clamp(900 / max(d, 1), 5, 12), 2, RED, 0.1)
			end
		end
	end
	G:text(W / 2, 196, "RECON  " .. math.ceil(left), 13, GREEN, 0.5, Canvas.BOLD)
end

-- on foot: what stands on the base with an empty driver's seat, and how far it is
local CALLED = { jet = "JET", heli = "HELICOPTER", tank = "TANK", ifv = "FIGHTING VEHICLE", apc = "TRANSPORT", car = "JEEP", boat = "BOAT" }
local function rides(W, HH, from: Vector3)
	local side = me:GetAttribute("Side")
	local named = {} -- where names already stand: seen from afar the base is a crowd
	for v in View.list do
		if v.id == 0 or v.team ~= side or v.dead or v.down or (v.model:GetAttribute("Pilot") or 0) ~= 0 then
			continue
		end
		local waits = v.model:GetAttribute("For")
		local dist = (v.pos - from).Magnitude
		if dist < 34 or dist > 1500 or (waits and waits ~= me.UserId) then
			continue
		end
		local p, front = proj(v.pos + Vector3.new(0, 15, 0))
		if front and p.X > 0 and p.X < W and p.Y > 0 and p.Y < HH then
			local mine = Wallet.owns(v.type)
			local c = if waits then AMBER elseif mine then GREEN else DIM
			local text = if mine then BONE else DIM
			local a = clamp(dist / 5000, 0, 0.3)
			G:line(p.X - 9, p.Y - 7, p.X, p.Y + 4, 4, c, a)
			G:line(p.X + 9, p.Y - 7, p.X, p.Y + 4, 4, c, a)
			local free = true
			for _, q in named do
				free = free and (abs(q.X - p.X) > 120 or abs(q.Y - p.Y) > 40)
			end
			if not free then
				continue
			end
			table.insert(named, p)
			G:text(p.X, p.Y - 20, CALLED[v.d.class] or v.d.name, 16, text, 0.5, Canvas.BOLD, a)
			G:text(p.X, p.Y - 37, if not mine then "LOCKED" elseif dist < 260 or waits then v.d.name else string.format("%d m", dist / 3), 13, text, 0.5, Canvas.BOLD, a + 0.1)
		end
	end
end

-- how to get going and how to get out, while it matters
local function ropes(W, HH, h)
	local v = h.view
	if Settings.touch or v.dead then
		return
	end
	local new = Pilot.aboard() < 14
	local step = Pilot.canStep()
	if not new and (not step or v.vel.Magnitude > 5) then
		return
	end
	local how = if v.d.class == "jet" then "SHIFT  full throttle    MOUSE  steer" elseif v.d.class == "heli" then "SHIFT  climb    W A S D  fly    MOUSE  turn" else "W A S D  drive    SPACE  brake"
	local leave = if step then Controls.LABEL.Enter .. "  get out" else Controls.LABEL.Exit .. "  bail out"
	G:text(W / 2, HH - 134, how .. "    " .. leave, 14, BONE, 0.5, Canvas.BOLD, 0.1)
end

H.ray = RaycastParams.new()
H.ray.FilterType = Enum.RaycastFilterType.Exclude
H.ray.CollisionGroup = "Projectile"

-- north-up is useless at 700 km/h: the scope turns with you
local function scope(x: number, y: number, r: number, own, heading: number, range: number, col: Color3)
	if Settings.touch then
		x, y, r = 84, 150, 62
	end
	G:dot(x, y, r, INK, 0.52)
	G:ring(x, y, r, 1.5, col, 0.35)
	G:ring(x, y, r / 2, 1, col, 0.75)
	G:line(x, y - r, x, y - r + 8, 2, col)
	local function plot(p: Vector3): (number, number, number)
		local dx, dz = p.X - own.X, p.Z - own.Z
		local c, s = cos(heading), sin(heading)
		local rx, ry = dx * c - dz * s, dx * s + dz * c
		local d = math.sqrt(rx * rx + ry * ry) / range
		local k = if d > 1 then 1 / d else 1
		return x + rx / range * r * k, y + ry / range * r * k, d
	end
	for _, z in zones do
		local px, py = plot(z:GetAttribute("Position"))
		local owner = z:GetAttribute("Owner")
		G:text(px, py, z.Name, 11, if owner then relation(owner) else BONE, 0.5, Canvas.BOLD)
	end
	local side = me:GetAttribute("Side")
	if range < 400 then -- block maps: teammates, and everybody who has just fired
		for _, m in H.friends() do
			local px, py, dd = plot(m.Position)
			if dd <= 1 then
				G:dot(px, py, 3, rgb(110, 184, 255))
			end
		end
		for i = #H.noise, 1, -1 do
			local q = H.noise[i]
			local age = os.clock() - q[2]
			if age > 1.6 then
				table.remove(H.noise, i)
			else
				local px, py, dd = plot(q[1])
				if dd <= 1.3 then
					G:dot(px, py, 3.5, RED, age / 1.6)
				end
			end
		end
		for _, s in { "Volk", "Sokol" } do
			local pos = match:GetAttribute("Flag" .. s) and match:GetAttribute("Flag" .. s .. "Pos")
			if pos then
				local px, py = plot(pos)
				G:rect(px - 4, py - 4, 8, 7, relation(s))
			end
		end
	end
	for v in View.list do
		if v.id ~= 0 and not v.down and (v.model:GetAttribute("Pilot") or 0) ~= 0 and (v.pos - own).Magnitude > 1 then
			local friend = v.team == side
			local px, py, dd = plot(v.pos)
			if dd <= 1 and (friend or v.seen) then
				local c = if friend then rgb(110, 184, 255) else RED
				if v.d.air then
					local l = v.cf.LookVector
					local cc, ss = cos(heading), sin(heading)
					local lx, ly = l.X * cc - l.Z * ss, l.X * ss + l.Z * cc
					G:line(px - lx * 4, py - ly * 4, px + lx * 6, py + ly * 6, 2.5, c)
				else
					G:rect(px - 2.5, py - 2.5, 5, 5, c)
				end
			end
		end
	end
	for _, part in spotted do
		if part.Parent then
			local px, py, dd = plot(part.Position)
			if dd <= 1 then
				G:dot(px, py, 2.5, RED)
			end
		end
	end
	local cores = match:FindFirstChild("Cores")
	for _, c in if cores then cores:GetChildren() else {} do
		if (c:GetAttribute("Health") or 0) > 0 then
			local px, py = plot(c:GetAttribute("Position"))
			G:text(px, py, tostring(c:GetAttribute("Index")), 11, relation(c:GetAttribute("Side")), 0.5, Canvas.BOLD)
		end
	end
	for _, m in Fx.missiles do
		local px, py, dd = plot(m.pos)
		if dd <= 1 then
			G:dot(px, py, 2, AMBER)
		end
	end
	G:text(x + r - 4, y + r - 2, string.format("%d", range / 100), 10, col, 1, Canvas.MONO, 0.4)
end

local function compass(W, y: number, heading: number, col: Color3)
	local cx = W / 2
	local deg = math.deg(heading) % 360
	for d = -50, 50, 5 do
		local v = (floor(deg / 5 + 0.5) * 5 + d) % 360
		local off = (v - deg + 540) % 360 - 180
		if abs(off) < 46 then
			local x = cx + off * 4.4
			local a = clamp(abs(off) / 46, 0, 1) ^ 2
			if v % 30 == 0 then
				local name = ({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[v] or string.format("%02d", v / 10)
				G:text(x, y, name, 13, col, 0.5, Canvas.BOLD, a)
			else
				G:line(x, y - 3, x, y + 3, 1.5, col, a)
			end
		end
	end
	G:line(cx - 5, y + 14, cx, y + 9, 2, col)
	G:line(cx + 5, y + 14, cx, y + 9, 2, col)
end

-- Damage panel: the vehicle from above, every part in the colour of its state.
local function modules(x: number, y: number, view, col: Color3)
	local m = view.model
	local d = view.d
	local function state(name: string): number
		return m:GetAttribute(name) or 1
	end
	local blink = os.clock() % 0.5 < 0.25
	local function tint(v: number): (Color3, number)
		if v <= 0.02 then
			return if blink then RED else INK, 0.25
		elseif v < 0.35 then
			return RED, 0.05
		elseif v < 0.75 then
			return AMBER, 0.1
		end
		return BONE, 0.4
	end
	local function limb(name: string, x1, y1, x2, y2, th)
		local c, a = tint(state(name))
		G:line(x + x1, y + y1, x + x2, y + y2, th, c, a)
	end
	local hp = clamp((m:GetAttribute("Health") or 0) / (m:GetAttribute("MaxHealth") or 1), 0, 1)
	local hc = if hp > 0.6 then col elseif hp > 0.3 then AMBER else RED
	G:rect(x - 46, y - 44, 92, 88, INK, 0.62)
	if d.class == "jet" then
		limb("wingL", -5, -2, -34, 12, 11)
		limb("wingR", 5, -2, 34, 12, 11)
		limb("tail", -14, 32, 14, 32, 8)
		limb("pilot", 0, -36, 0, -20, 7)
		limb("fuel", 0, -18, 0, 6, 10)
		limb("engine", 0, 8, 0, 27, 12)
	elseif d.class == "heli" then
		limb("tail", 0, 10, 0, 38, 5)
		limb("pilot", 0, -32, 0, -20, 13)
		limb("fuel", 0, -18, 0, -6, 14)
		limb("engine", 0, -4, 0, 9, 13)
		limb("rotor", -30, -22, 30, 4, 3)
		limb("rotor", -30, 4, 30, -22, 3)
	else
		if not d.boat then
			limb("trackL", -20, -30, -20, 32, 7)
			limb("trackR", 20, -30, 20, 32, 7)
		end
		limb("fuel", 0, -30, 0, -16, 26)
		limb("engine", 0, 20, 0, 34, 26)
		if d.turret then
			limb("turret", 0, -12, 0, 12, 22)
			limb("gun", 0, -40, 0, -13, 5)
		end
	end
	G:rect(x - 46, y + 47, 92, 5, INK, 0.45)
	G:rect(x - 46, y + 47, 92 * hp, 5, hc)
	local crew = m:GetAttribute("CrewMax") or 0
	if crew > 0 then
		local alive = m:GetAttribute("Crew") or crew
		for i = 1, crew do
			G:dot(x + 56, y + 40 - (i - 1) * 13, 4.5, if i <= alive then BONE else RED, if i <= alive then 0.1 else 0.45)
		end
	end
	local ext = m:GetAttribute("Ext") or 0
	if m:GetAttribute("Fire") then
		G:text(x, y - 56, "FIRE", 14, if blink then RED else AMBER, 0.5, Canvas.BOLD)
	elseif m:GetAttribute("Servicing") then
		G:text(x, y - 56, "REARMING AND REPAIRING", 13, AMBER, 0.5, Canvas.BOLD)
	elseif m:GetAttribute("RepairAt") then
		local left = m:GetAttribute("RepairAt") - workspace:GetServerTimeNow()
		local f = clamp(1 - left / max(m:GetAttribute("RepairFor") or 1, 1), 0, 1)
		G:text(x, y - 66, string.format("REPAIRING  %d s", max(0, math.ceil(left))), 13, AMBER, 0.5, Canvas.BOLD)
		G:rect(x - 60, y - 55, 120, 4, INK, 0.4)
		G:rect(x - 60, y - 55, 120 * f, 4, AMBER)
	elseif ext > 0 and not Settings.touch then
		G:text(x - 52, y + 40, "EXT " .. ext, 10, DIM, 1)
	end
end

-- things the crew must know, and the key that answers each of them
local function emergencies(list, view)
	local m = view.model
	local d = view.d
	local r = if Settings.touch then "REPAIR" else Controls.LABEL.Reload
	local x = if Settings.touch then "EXIT" else Controls.LABEL.Exit
	if m:GetAttribute("PilotOut") then
		table.insert(list, { "PILOT KNOCKED OUT", RED, true })
	elseif m:GetAttribute("Doomed") then
		table.insert(list, { "AIRCRAFT LOST:  BAIL OUT [" .. x .. "]", RED, true })
	end
	if m:GetAttribute("Fire") then
		local n = m:GetAttribute("Ext") or 0
		table.insert(list, { if n > 0 then "FIRE:  EXTINGUISHER [" .. r .. "]" else "FIRE:  NO EXTINGUISHER LEFT", RED, true })
	end
	if d.air then
		if (m:GetAttribute("engine") or 1) <= 0.02 then
			table.insert(list, { if d.class == "jet" then "ENGINE OUT:  GLIDE AND LAND" else "ENGINE OUT:  AUTOROTATE", AMBER, false })
		end
		if (m:GetAttribute("fuel") or 1) < 0.4 then
			table.insert(list, { "FUEL LEAK", AMBER, false })
		end
		return
	end
	if m:GetAttribute("NoDriver") then
		table.insert(list, { if d.boat then "HELMSMAN OUT:  CREW IS MOVING UP" else "DRIVER OUT:  CREW IS MOVING UP", AMBER, true })
	end
	if m:GetAttribute("NoGunner") then
		table.insert(list, { "GUNNER OUT:  CREW IS MOVING UP", AMBER, true })
	end
	if m:GetAttribute("Flooding") then
		table.insert(list, { "TAKING ON WATER", RED, true })
	end
	if not m:GetAttribute("RepairAt") and not m:GetAttribute("Fire") then
		local bad
		for _, q in { { "trackL", if d.tracked then "TRACK BROKEN" else "TYRES SHREDDED" }, { "trackR", if d.tracked then "TRACK BROKEN" else "TYRES SHREDDED" }, { "engine", "ENGINE DEAD" }, { "gun", "GUN DESTROYED" }, { "turret", "TURRET JAMMED" } } do
			if (m:GetAttribute(q[1]) or 1) <= 0.05 then
				bad = q[2]
				break
			end
		end
		if bad or m:GetAttribute("Flooding") then
			table.insert(list, { (if bad then bad .. ":  " else "") .. (if view.vel.Magnitude > 8 then "STOP AND REPAIR [" else "REPAIR [") .. r .. "]", if bad then RED else AMBER, true })
		end
	end
end

local function weapons(W, HH, h, view, col: Color3)
	local d = view.d
	local x, y = W - 28, HH - 42
	if Settings.touch then
		x, y = W - 92, 26 -- the thumbs own the lower corners: one line for the selected store, up top
		local i = h.weapon or 1
		local w = WDefs[d.weapons[i][1]]
		local n = h.ammo and h.ammo(i) or 0
		G:text(x - 46, y, w.name, 15, col, 1, Canvas.BOLD)
		G:text(x, y, tostring(n), 17, if n == 0 then RED else col, 1, Canvas.BOLD)
		local fl = view.model:GetAttribute("Flares") or d.flares
		if fl then
			G:text(x, y + 22, "FLARES " .. fl, 12, if fl < 9 then AMBER else col, 1)
		end
		return
	end
	local flares = view.model:GetAttribute("Flares") or d.flares
	if flares then
		G:text(x, y, "FLARES " .. flares, 13, if flares < 9 then AMBER else col, 1)
		G:text(x - 122, y, "F", 11, DIM, 1)
		y -= 22
	end
	for i = #d.weapons, 1, -1 do
		local w = WDefs[d.weapons[i][1]]
		local n = h.ammo and h.ammo(i) or 0
		local sel = h.weapon == i or (d.air and w.kind == "gun")
		local c = if n == 0 then RED elseif sel then col else DIM
		if h.weapon == i then
			G:rect(x - 212, y - 10, 216, 20, col, 0.86)
			G:rect(x + 1, y - 10, 3, 20, col)
		end
		G:text(x - 44, y, w.name, 13, c, 1, if sel then Canvas.BOLD else Canvas.MONO)
		G:text(x - 6, y, tostring(n), 14, c, 1, Canvas.BOLD)
		G:text(x - 204, y, tostring(i), 11, DIM, 0)
		y -= 22
	end
end

-- aircraft ----------------------------------------------------------------------------------
local function heading(v: Vector3): number
	return math.atan2(v.X, -v.Z)
end

local function tape(x: number, y: number, hh: number, value: number, step: number, per: number, right: boolean, col: Color3, fmt)
	-- moving scale with the live value boxed in the middle
	local dir = if right then 1 else -1
	local first = floor((value - hh / per * step) / step) * step
	for v = max(first, 0), value + hh / per * step, step do
		local py = y - (v - value) / step * per
		if abs(py - y) < hh and abs(py - y) > 15 then
			local major = floor(v / step + 0.5) % 2 == 0
			G:line(x, py, x + dir * (if major then 9 else 5), py, 1.5, col, 0.1)
			if major then
				G:text(x + dir * 14, py, fmt(v), 11, col, if right then 0 else 1)
			end
		end
	end
	G:line(x, y - hh, x, y + hh, 1.5, col, 0.45)
	local w = 66
	local bx = if right then x + 6 else x - 6 - w
	G:rect(bx, y - 13, w, 26, INK, 0.35)
	G:box(bx, y - 13, w, 26, 1.5, col)
	G:text(bx + w / 2, y, fmt(value), 17, col, 0.5, Canvas.BOLD)
end

local function comma(v: number): string
	return tostring(floor(v + 0.5))
end

local function warnings(cx, y, list)
	for _, w in list do
		local on = not w[3] or os.clock() % 0.4 < 0.24
		if on then
			G:text(cx, y, w[1], 17, w[2], 0.5, Canvas.BOLD)
		end
		y += 22
	end
end

local function threats(view): { any }
	local list = {}
	local own = view.pos
	for i = #launches, 1, -1 do
		if os.clock() - launches[i].t > 9 then
			table.remove(launches, i)
		end
	end
	local closest
	for _, m in Fx.missiles do
		if m.target == view.id then
			local dist = (m.pos - own).Magnitude
			if not closest or dist < closest[2] then
				closest = { m, dist }
			end
		end
	end
	if closest then
		table.insert(list, closest)
	end
	return list
end

local function rwr(x, y, r, view, col)
	if Settings.touch then
		x, y, r = 192, 178, 34
	end
	local cf = view.cf
	local head = heading(cf.LookVector)
	G:dot(x, y, r, INK, 0.52)
	G:ring(x, y, r, 1.5, col, 0.4)
	G:line(x - 4, y, x + 4, y, 1.5, col)
	G:line(x, y - 6, x, y + 4, 1.5, col)
	G:text(x, y + r + 10, "RWR", 10, col, 0.5, Canvas.MONO, 0.3)
	local spikes = 0
	for v in View.list do
		if v.team ~= view.team and v.d.class == "jet" and not v.down and v.id ~= 0 then
			local rel = view.pos - v.pos
			local dist = rel.Magnitude
			if dist < 5600 and dist > 1 and v.cf.LookVector:Dot(rel.Unit) > 0.9 then
				spikes += 1
				local a = heading(-rel) - head
				local rr = r * clamp(dist / 5600, 0.3, 0.92)
				G:text(x + sin(a) * rr, y - cos(a) * rr, string.match(v.d.name, "%d+") or "?", 11, AMBER, 0.5, Canvas.BOLD)
			end
		end
	end
	for _, m in Fx.missiles do
		if m.target == view.id and os.clock() % 0.3 < 0.2 then
			local rel = m.pos - view.pos
			local a = heading(rel) - head
			G:line(x + sin(a) * r * 0.3, y - cos(a) * r * 0.3, x + sin(a) * r, y - cos(a) * r, 3, RED)
		end
	end
	if spikes > 0 and os.clock() > H.ping then
		H.ping = os.clock() + 2.4
		Audio.ui("rwr_search", 0.3, 0.8)
	end
end

local function direction(from: Vector3, dir: Vector3): (Vector2, boolean)
	return proj(from + dir * 3000)
end

local function ladder(eye: Vector3, view, col, W, HH)
	local cf = view.cf
	local look = cf.LookVector
	local h = heading(look)
	for p = -80, 80, 10 do
		local pr = rad(p)
		local function at(yaw)
			return direction(eye, Vector3.new(sin(h + yaw) * cos(pr), sin(pr), -cos(h + yaw) * cos(pr)))
		end
		local wide = if p == 0 then 0.3 else 0.1
		local gap = if p == 0 then 0.07 else 0.045
		local a, fa = at(-wide)
		local b, fb = at(-gap)
		local c, fc = at(gap)
		local e, fe = at(wide)
		if fa and fb and fc and fe then
			local mid = (b + c) / 2
			local off = (mid - Vector2.new(W / 2, HH / 2)).Magnitude
			if off < HH * 0.36 then
				local al = clamp(off / (HH * 0.36), 0.12, 1) ^ 2 * 0.8 + 0.1
				if p < 0 then -- dashed below the horizon
					for _, s in { { a, b }, { c, e } } do
						local q = s[2] - s[1]
						G:line(s[1].X, s[1].Y, s[1].X + q.X * 0.4, s[1].Y + q.Y * 0.4, 1.5, col, al)
						G:line(s[1].X + q.X * 0.6, s[1].Y + q.Y * 0.6, s[2].X, s[2].Y, 1.5, col, al)
					end
				else
					G:line(a.X, a.Y, b.X, b.Y, 1.5, col, al)
					G:line(c.X, c.Y, e.X, e.Y, 1.5, col, al)
				end
				if p ~= 0 then
					G:text(a.X - 4, a.Y, tostring(abs(p)), 11, col, 1, Canvas.MONO, al)
					G:text(e.X + 4, e.Y, tostring(abs(p)), 11, col, 0, Canvas.MONO, al)
				end
			end
		end
	end
end

local function aircraft(W, HH, h)
	local view = h.view
	local d, info, sim = view.d, h.info or {}, h.sim
	if not sim then
		return
	end
	local jet = d.class == "jet"
	local cam = workspace.CurrentCamera.CFrame
	local col = GREEN
	local cx, cy = W / 2, HH / 2
	local cf = view.cf
	local speed = view.vel.Magnitude
	local alt = cf.Y - Pilot.world.sea
	local ground = max(Pilot.world:height(cf.X, cf.Z), Pilot.world.sea)
	local agl = cf.Y - ground
	-- flight symbology, projected through the real camera so it stays conformal
	local bs, bf = direction(cam.Position, cf.LookVector)
	if bf then
		G:line(bs.X - 26, bs.Y, bs.X - 9, bs.Y, 2, col)
		G:line(bs.X + 9, bs.Y, bs.X + 26, bs.Y, 2, col)
		G:line(bs.X - 9, bs.Y, bs.X, bs.Y + 8, 2, col)
		G:line(bs.X + 9, bs.Y, bs.X, bs.Y + 8, 2, col)
	end
	if jet and speed > 20 then
		local vp, vf = direction(cam.Position, view.vel.Unit)
		if vf then
			G:ring(vp.X, vp.Y, 7, 2, col)
			G:line(vp.X - 18, vp.Y, vp.X - 7, vp.Y, 2, col)
			G:line(vp.X + 7, vp.Y, vp.X + 18, vp.Y, 2, col)
			G:line(vp.X, vp.Y - 14, vp.X, vp.Y - 7, 2, col)
		end
		if h.fp then
			ladder(cam.Position, view, col, W, HH)
		end
	end
	if h.aim and Controls.device ~= "gamepad" then
		local ap, af = direction(cam.Position, h.aim)
		if af then
			G:ring(ap.X, ap.Y, if jet then 15 else 12, 2, BONE, 0.15)
			G:dot(ap.X, ap.Y, 2, BONE)
		end
	end
	local tx = if jet then 250 else 220
	tape(cx - tx, cy, 118, speed * Config.KMH, 50, 26, false, col, comma)
	tape(cx + tx, cy, 118, alt * 3, 100, 26, true, col, comma)
	G:text(cx - tx - 38, cy + 136, "km/h", 11, col, 0.5, Canvas.MONO, 0.3)
	G:text(cx + tx + 38, cy + 136, "m", 11, col, 0.5, Canvas.MONO, 0.3)
	local vs = view.vel.Y
	G:line(cx + tx - 6, cy, cx + tx - 6, cy - clamp(vs, -80, 80), 3, col, 0.1)
	if agl < 420 then
		G:text(cx + tx + 38, cy + 160, "R " .. comma(agl * 3), 13, if agl < 90 and vs < -15 then RED else col, 0.5, Canvas.BOLD)
	end
	-- left block: energy state
	local lx, ly = cx - tx - 72, cy + 160
	if jet then
		G:text(lx, ly, string.format("M %.2f", speed / Config.SOUND_SPEED), 13, col, 0)
		G:text(lx, ly + 17, string.format("G %.1f", info.g or 1), 13, if (info.g or 1) > d.gmax - 0.6 then AMBER else col, 0)
		G:text(lx, ly + 34, string.format("a %.0f", math.deg(info.alpha or 0)), 13, if info.stall then RED else col, 0)
	else
		G:text(lx, ly, string.format("NR %d%%", (sim.rpm or 0) * 100), 13, if (sim.rpm or 0) < 0.8 then AMBER else col, 0)
		G:text(lx, ly + 17, string.format("VS %+.0f", vs * Config.KMH / 3.6), 13, if info.vrs and info.vrs > 0.2 then RED else col, 0)
	end
	-- throttle / collective
	local bx, by, bh = cx - tx - 104, cy - 70, 140
	if jet then
		G:box(bx, by, 9, bh, 1.5, col, 0.35)
		local t = clamp((sim.spool or 0) / 1.1, 0, 1)
		local dry = 0.92 / 1.1
		G:rect(bx, by + bh * (1 - min(t, dry)), 9, bh * min(t, dry), col, 0.2)
		if t > dry then
			G:rect(bx, by + bh * (1 - t), 9, bh * (t - dry), AMBER)
		end
		G:line(bx - 5, by + bh * (1 - sim.u.throttle / 1.1), bx + 14, by + bh * (1 - sim.u.throttle / 1.1), 2, BONE)
		G:line(bx, by + bh * (1 - dry), bx + 9, by + bh * (1 - dry), 1.5, AMBER)
		G:text(bx + 4, by + bh + 12, if sim.u.throttle > 0.93 then "AB" else string.format("%d", sim.u.throttle / 0.92 * 100), 12, if sim.u.throttle > 0.93 then AMBER else col, 0.5)
	else
		G:box(bx, by, 9, bh, 1.5, col, 0.35)
		local c = sim.u.collective * 0.5 + 0.5
		G:rect(bx, by + bh * (1 - c) - 2, 9, 4, col)
	end
	-- configuration
	local chips = {}
	if jet then
		if view.gear > 0.02 then
			table.insert(chips, { if view.gear > 0.98 then "GEAR" else "GEAR ~", view.gear > 0.98 })
		end
		if sim.u.flaps > 0.5 then
			table.insert(chips, { "FLAPS", true })
		end
		if sim.u.brake > 0.5 then
			table.insert(chips, { if sim.onGround then "BRAKE" else "AIRBRAKE", true })
		end
	end
	if not h.instructor then
		table.insert(chips, { "DIRECT", false })
	end
	for i, c in chips do
		G:text(cx - tx - 4, cy + 143 + i * 17, c[1], 13, if c[2] then col else AMBER, 0, Canvas.BOLD)
	end
	-- target cues ---------------------------------------------------------------------------
	local w = h.weapon and WDefs[d.weapons[h.weapon][1]]
	if h.target then
		local p, f = proj(h.target.pos)
		if f then
			local c = if h.locked then RED else AMBER
			local s = 34 - 14 * h.lockT
			G:diamond(p.X, p.Y, s, 2.5, c)
			G:text(p.X, p.Y + s + 14, if h.locked then "LOCK" else "SEEK", 13, c, 0.5, Canvas.BOLD)
		end
	elseif w and (w.seeker == "ir" or w.seeker == "radar") and bf then
		G:ring(bs.X, bs.Y, HH * 0.5 * math.tan(rad(w.cone * 0.55)) / math.tan(rad(workspace.CurrentCamera.FieldOfView / 2)), 1, col, 0.72)
	end
	if h.lead then
		local p, f = proj(h.lead)
		if f and h.range < 1400 then
			G:ring(p.X, p.Y, 10, 2, RED)
			G:dot(p.X, p.Y, 2, RED)
			local q, qf = proj(h.leadView.pos)
			if qf then
				G:line(p.X, p.Y, q.X, q.Y, 1, RED, 0.6)
			end
		end
	end
	if h.ccip then
		local p, f = proj(h.ccip)
		if f then
			G:ring(p.X, p.Y, 17, 2, col)
			G:dot(p.X, p.Y, 2.5, col)
			if bf then
				G:line(bs.X, bs.Y + 10, p.X, p.Y - 17, 1.5, col, 0.4)
			end
		end
	end
	if w and w.seeker == "laser" and h.designate then
		local p, f = proj(h.designate)
		if f then
			G:box(p.X - 13, p.Y - 13, 26, 26, 2, if h.held then AMBER else col)
			G:text(p.X, p.Y + 26, if h.held then "DESIGNATED" else "T  HOLD POINT", 11, if h.held then AMBER else col, 0.5)
		end
	end
	-- warnings
	local list = {}
	emergencies(list, view)
	for _, t in threats(view) do
		table.insert(list, { string.format("MISSILE  %.1f  FLARES [F]", t[2] / 1000), RED, true })
		if os.clock() > H.beep then
			H.beep = os.clock() + clamp(t[2] / 3000, 0.12, 0.7)
			Audio.ui("rwr_lock", 0.7, 1.5)
		end
	end
	if jet then
		if info.stall and not sim.onGround then
			table.insert(list, { "STALL", RED, true })
		end
		if not sim.onGround and vs < -20 and agl / -vs < 4.2 and (sim.u.gear < 0.5 or vs < -60) then
			table.insert(list, { "PULL UP", RED, true })
			if os.clock() > H.pull then
				H.pull = os.clock() + 0.6
				Audio.ui("stall", 0.7, 1.3)
			end
		elseif agl < 120 and speed < d.vc * 0.62 and sim.u.gear < 0.5 and not sim.onGround then
			table.insert(list, { "GEAR  [G]", AMBER, true })
		end
	else
		if info.vrs and info.vrs > 0.2 then
			table.insert(list, { "VORTEX RING: FLY OUT", RED, true })
		end
		if info.overspeed then
			table.insert(list, { "OVERSPEED", AMBER, true })
		end
	end
	local pos = cf.Position
	if max(abs(pos.X), abs(pos.Z)) > Config.AIR_LIMIT - 900 then
		table.insert(list, { "LEAVING THE BATTLE AREA: TURN BACK", RED, true })
	end
	warnings(cx, cy - 190, list)
	compass(W, 112, heading(cf.LookVector), col)
	scope(112, HH - 118, 82, cf.Position, heading(cf.LookVector), if jet then 4200 else 2000, col)
	if jet then
		rwr(250, HH - 90, 44, view, col)
	end
	weapons(W, HH, h, view, col)
	modules(cx, HH - 66, view, col)
end

-- armour -----------------------------------------------------------------------------------------
local function ground(W, HH, h)
	local view = h.view
	local d = view.d
	local cx, cy = W / 2, HH / 2
	local col = BONE
	local speed = view.vel.Magnitude
	local w = h.weapon and WDefs[d.weapons[h.weapon][1]]
	local ready = (h.reload or 0) <= 0
	mask.Visible = h.sight
	if h.sight then
		local r = min(W, HH) * 0.47
		maskParts[1].Position, maskParts[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(cx - r * 1.5, HH)
		maskParts[2].Position, maskParts[2].Size = UDim2.fromOffset(cx + r * 1.5, 0), UDim2.fromOffset(W, HH)
		maskParts[3].Position, maskParts[3].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(W, cy - r)
		maskParts[4].Position, maskParts[4].Size = UDim2.fromOffset(0, cy + r), UDim2.fromOffset(W, HH)
		col = GREEN
		-- stadia: chevron with range drops
		G:line(cx - 9, cy + 9, cx, cy, 2, col)
		G:line(cx + 9, cy + 9, cx, cy, 2, col)
		for i = 1, 4 do
			local ww = 22 - i * 3
			G:line(cx - ww, cy + 16 + i * 22, cx + ww, cy + 16 + i * 22, 1.5, col, 0.25)
			G:text(cx + ww + 6, cy + 16 + i * 22, tostring(i * 4), 10, col, 0, Canvas.MONO, 0.3)
		end
		for s = -1, 1, 2 do
			for i = 1, 5 do
				local x = cx + s * (30 + i * 24)
				G:line(x, cy, x, cy + (if i % 2 == 0 then 12 else 7), 1.5, col, 0.25)
			end
		end
		G:text(cx - r * 1.5 + 24, cy - r + 24, "x" .. (h.mag or 3), 15, col, 0, Canvas.BOLD)
		G:text(cx, cy - 74, if h.range then string.format("%04d m", h.range) else "----", 17, if h.range then col else DIM, 0.5, Canvas.BOLD)
	end
	if d.turret then
		if h.bore then
			local p, f = proj(h.bore)
			if f then
				local c = if ready then (if h.slewing then AMBER else GREEN) else DIM
				if w and (w.size or 0) >= 0.8 or h.sight then
					G:ring(p.X, p.Y, 13, 2, c)
				else
					for a = 0, 3 do
						local t = a * math.pi / 2
						G:line(p.X + cos(t) * 8, p.Y + sin(t) * 8, p.X + cos(t) * 16, p.Y + sin(t) * 16, 2, c)
					end
				end
				G:dot(p.X, p.Y, 1.8, c)
				if not ready then
					G:rect(p.X - 26, p.Y + 24, 52, 4, INK, 0.4)
					G:rect(p.X - 26, p.Y + 24, 52 * (1 - h.reload), 4, AMBER)
				end
			end
		end
		if not h.sight then
			G:line(cx - 11, cy, cx - 4, cy, 2, BONE, 0.25)
			G:line(cx + 4, cy, cx + 11, cy, 2, BONE, 0.25)
			G:line(cx, cy + 4, cx, cy + 11, 2, BONE, 0.25)
			if h.range and w then
				G:text(cx + 34, cy + 22, string.format("%d m", h.range), 12, if h.range > (w.range or 2600) then RED else BONE, 0, Canvas.MONO, 0.15)
			end
		end
	end
	-- hull / turret clock
	local x, y = 246, HH - 92
	local cam = workspace.CurrentCamera.CFrame.LookVector
	local rel = heading(view.cf.LookVector) - heading(cam)
	local c, s = cos(rel), sin(rel)
	local function pt(px, py)
		return x + px * c - py * s, y + px * s + py * c
	end
	local ax, ay = pt(-14, -24)
	local bx, by = pt(14, -24)
	local ex, ey = pt(14, 24)
	local fx, fy = pt(-14, 24)
	G:line(ax, ay, bx, by, 2.5, col)
	G:line(bx, by, ex, ey, 2, col, 0.3)
	G:line(ex, ey, fx, fy, 2, col, 0.3)
	G:line(fx, fy, ax, ay, 2, col, 0.3)
	if d.turret then
		local t = rel - view.yaw
		G:ring(x, y, 9, 2, col, 0, 0.6)
		G:line(x, y, x + sin(t) * 34, y - cos(t) * 34, 3, AMBER)
	end
	G:text(x, HH - 38, string.format("%d km/h", speed * 1.2), 15, BONE, 0.5, Canvas.BOLD)
	if d.aps then
		G:text(x, HH - 20, "AFGHANIT ACTIVE", 10, GREEN, 0.5)
	end
	compass(W, 112, heading(cam), BONE)
	scope(112, HH - 118, 82, view.pos, heading(cam), 1500, BONE)
	weapons(W, HH, h, view, GREEN)
	modules(cx, HH - 66, view, GREEN)
	local list = {}
	emergencies(list, view)
	for _, t in threats(view) do
		table.insert(list, { string.format("INCOMING  %.0f m   SMOKE [F]", t[2]), RED, true })
	end
	warnings(cx, cy - 190, list)
end

-- eliminations in a row, the rewards on the way, and the experience bar
local SHORT = { Recon = "RECON", Airstrike = "AIRSTRIKE", Gunship = "GUNSHIP", Barrage = "BARRAGE" }
local function meter(W, HH)
	local n = me:GetAttribute("Streak") or 0
	local has = {}
	for _, id in string.split(me:GetAttribute("Rewards") or "", ",") do
		has[id] = true
	end
	local x, y = 30, HH - 252
	local w, hgt = 72, 24
	if Settings.touch then
		x, y, w, hgt = 164, 96, 62, 20
	end
	G:text(x, y - 13, "STREAK " .. n, 14, if n > 0 then AMBER else DIM, 0, Canvas.BOLD)
	for i, d in Streaks.LIST do
		local bx = x + (i - 1) * (w + 4)
		local cool = (me:GetAttribute("Cool" .. d.id) or 0) - workspace:GetServerTimeNow()
		G:rect(bx, y, w, hgt, INK, 0.35)
		if has[d.id] then
			G:rect(bx, y, w, hgt, if cool > 0 then DIM else AMBER, if cool > 0 then 0.5 else 0.05)
		else
			G:rect(bx, y + hgt - 4, w * clamp(n / d.at, 0, 1), 4, AMBER, 0.2)
		end
		G:text(bx + w / 2, y + hgt / 2 - (if has[d.id] then 0 else 1), if cool > 0 then SHORT[d.id] .. " " .. math.ceil(cool) else SHORT[d.id], 10, if has[d.id] and cool <= 0 then INK else BONE, 0.5, Canvas.BOLD, if has[d.id] then 0 else 0.25)
	end
	-- level
	local l, into, need = Progress.at(Wallet.xp or 0)
	local lx, ly, lw = 30, HH - 14, 164
	if Settings.touch then
		lx, ly, lw = W / 2 - 90, HH - 10, 180
	end
	G:text(lx, ly, "LV " .. l, 13, AMBER, 0, Canvas.BOLD)
	G:rect(lx + 44, ly - 3, lw - 44, 6, INK, 0.35)
	G:rect(lx + 44, ly - 3, (lw - 44) * (if need > 0 then clamp(into / need, 0, 1) else 1), 6, AMBER)
end

-- achievements, missions: one after the other, in the place of the banner
local waiting, lastCount = {}, 0
function H.news(title: string, note: string)
	table.insert(waiting, { title, note })
	if #waiting > 6 then
		table.remove(waiting, 1)
	end
end

-- the next rules of a Rotation battle, or its last word
function H.leg(won: string?, _leg, part: string?, goal: string?)
	local mine = me:GetAttribute("Side")
	local first = if won == nil or won == "Draw" then "" elseif won == mine then "ROUND WON.  " else "ROUND LOST.  "
	H.banner = { if part then string.upper(part) else "LAST ROUND", first .. (goal or ""), os.clock() }
	Audio.ui("capture", 0.6)
end

local function infantry(W, HH, s)
	local cx, cy = W / 2, HH / 2
	if s.chute then
		G:text(cx, cy + 120, "CANOPY OPEN", 15, BONE, 0.5, Canvas.BOLD)
	end
	local gap = (if s.weapon.pellets then 26 else 7) + (s.bloom or 0) * 60 + ((s.steady or 1) - 1) * 16
	if s.scoped then
		-- glass sight: black surround, fine cross, range marks
		local r = min(W, HH) * 0.44
		G:rect(0, 0, cx - r, HH, INK, 0)
		G:rect(cx + r, 0, W - cx - r, HH, INK, 0)
		G:rect(cx - r, 0, r * 2, cy - r, INK, 0)
		G:rect(cx - r, cy + r, r * 2, HH - cy - r, INK, 0)
		G:ring(cx, cy, r + 60, 128, INK, 0)
		G:line(cx - r, cy, cx - 16, cy, 2, INK, 0)
		G:line(cx + 16, cy, cx + r, cy, 2, INK, 0)
		G:line(cx, cy + 16, cx, cy + r, 2, INK, 0)
		for i = 1, 4 do
			G:line(cx - 12 + i * 2, cy + 16 + i * 26, cx + 12 - i * 2, cy + 16 + i * 26, 2, INK, 0)
		end
		G:dot(cx, cy, 1.6, RED)
	elseif not s.zoom then
		for a = 0, 3 do
			local t = a * math.pi / 2
			G:line(cx + cos(t) * gap, cy + sin(t) * gap, cx + cos(t) * (gap + 8), cy + sin(t) * (gap + 8), 2, BONE, 0.1)
		end
	else
		G:dot(cx, cy, 1.8, RED)
	end
	local x, y = W - 28, HH - 46
	if Settings.touch then
		x, y = W - 92, 62
	end
	local w = s.weapon
	local b = s.build
	if b then -- the hammer: supplies, the chosen piece, and what a click does
		G:text(x, y - 32, "BUILDING SUPPLIES", 14, DIM, 1)
		G:text(x, y, string.format("%d", b.supplies), 34, if b.supplies < b.piece.cost then RED else BONE, 1, Canvas.BOLD)
		local by = HH - (if Settings.touch then 98 else 104)
		local wide, step = if Settings.touch then 1 else 2, if Settings.touch then 112 else 132 -- the BOARD button stands beside it
		for o = -wide, wide do
			local p = b.list[(b.index + o - 1) % #b.list + 1]
			local bx, half = cx + o * step, step / 2 - (if o == 0 then 0 else 6)
			G:rect(bx - half, by, half * 2, 40, if o == 0 then AMBER else INK, if o == 0 then 0.05 else 0.4)
			G:text(bx, by + 13, p.name, 15, if o == 0 then INK else BONE, 0.5, Canvas.BOLD)
			G:text(bx, by + 29, tostring(p.cost), 13, if o == 0 then INK elseif b.supplies < p.cost then RED else DIM, 0.5)
		end
		if b.act then
			G:text(cx, cy + 46, b.act, 17, AMBER, 0.5, Canvas.BOLD)
		elseif b.why then
			G:text(cx, cy + 46, b.why, 15, RED, 0.5, Canvas.BOLD)
		end
		if not Settings.touch then
			G:text(cx, by - 14, "CLICK build    WHEEL piece    R turn    X take away", 13, BONE, 0.5)
		end
	end
	if not b then
		G:text(x, y - 32, w.name, 14, DIM, 1)
		G:text(x - 62 - (if s.reserve > 99 then 14 else 0), y, tostring(s.mag), 34, if s.mag <= w.mag * 0.25 then AMBER else BONE, 1, Canvas.BOLD)
		G:text(x, y + 5, "/ " .. s.reserve, 17, DIM, 1)
	end
	if not Settings.touch then -- the rest of the kit
		G:text(x, y - 62, "4  Hammer", 13, if s.slot == 4 then AMBER else DIM, 1, if s.slot == 4 then Canvas.BOLD else nil)
		for i in s.arms do
			local on = i == s.slot
			G:text(x, y - 82 - (#s.arms - i) * 20, i .. "  " .. s.w[i].name, 13, if on then AMBER else DIM, 1, if on then Canvas.BOLD else nil)
		end
	end
	local gx = if Settings.touch then x - 130 else x - 158
	local boom = if s.charges > 0 then "SET OFF " .. s.charges else (if s.boom == "Satchel" then "SATCHEL " elseif s.boom == "Impact" then "IMPACT " else "FRAG ") .. s.frags
	G:text(gx, y - 8, (if Settings.touch then "" else Controls.LABEL.Enter .. "  ") .. boom, 14, if s.charges > 0 then AMBER elseif s.frags > 0 then BONE else DIM, 1)
	G:text(gx, y + 10, (if Settings.touch then "" else Controls.LABEL.Flaps .. "  ") .. "SMOKE " .. s.smokes, 14, if s.smokes > 0 then BONE else DIM, 1)
	if s.weapon.kind == "missile" and s.zoom then
		if s.target then
			local v, front = proj(s.target.pos)
			if front then
				local on = s.lock >= 1
				local size = 46 - 22 * s.lock
				G:bracket(v.X, v.Y, size, 2, if on then RED else AMBER)
				G:text(v.X, v.Y + size + 14, if on then "LOCKED" else "LOCKING", 13, if on then RED else AMBER, 0.5, Canvas.BOLD)
			end
		else
			G:text(cx, cy + 46, "NO TARGET", 13, DIM, 0.5, Canvas.BOLD)
		end
	end
	if s.reloading and not b then -- how far it is, and how this weapon is loaded
		G:text(cx, cy + 42, s.style or "RELOADING", 12, AMBER, 0.5, Canvas.BOLD)
		G:rect(cx - 47, cy + 53, 94, 8, INK, 0.3)
		if w.load == "shell" then
			local n = w.mag
			for i = 1, n do
				G:rect(cx - 45 + (i - 1) * 90 / n, cy + 55, 90 / n - 1.5, 4, if i <= s.mag then AMBER else DIM, if i <= s.mag then 0 else 0.6)
			end
		else
			G:rect(cx - 45, cy + 55, 90 * (s.progress or 0), 4, AMBER)
		end
	elseif not b and s.mag <= 0 and s.reserve <= 0 then
		G:text(cx, cy + 46, "NO AMMUNITION", 13, RED, 0.5, Canvas.BOLD)
	end
	local hp = clamp(s.health / 100, 0, 1)
	local hy = HH - (if Settings.touch then 44 else 48)
	G:rect(cx - 113, hy - 3, 226, 20, INK, 0.25)
	G:rect(cx - 110, hy, 220 * hp, 14, if hp < 0.35 then RED elseif s.shield > 0 then rgb(120, 220, 255) else GREEN)
	G:text(cx, hy + 7, tostring(math.ceil(s.health)), 13, if hp > 0.55 then INK else BONE, 0.5, Canvas.BOLD)
	if s.shield > 0 then
		G:text(cx, hy - 14, string.format("PROTECTED  %.0f", math.ceil(s.shield)), 13, rgb(120, 220, 255), 0.5, Canvas.BOLD)
	end
	if s.strike then -- choosing the place
		local d = s.strike
		G:rect(cx - 190, cy + 104, 380, 50, INK, 0.3)
		G:text(cx, cy + 119, string.upper(d.name), 19, AMBER, 0.5, Canvas.HEAD)
		G:text(cx, cy + 140, (if Settings.touch then "FIRE to call" else "FIRE to call    AIM to cancel    [" .. Controls.LABEL.Streak .. "] next"), 13, BONE, 0.5, Canvas.BOLD)
		if d.aimed then
			local p, front
			if s.mark then
				p, front = proj(s.mark)
			end
			if front then
				G:ring(p.X, p.Y, 26 + sin(os.clock() * 8) * 4, 3, RED)
				G:text(p.X, p.Y + 44, string.format("%d m", (s.mark - workspace.CurrentCamera.CFrame.Position).Magnitude / 3), 13, RED, 0.5, Canvas.BOLD)
			else
				G:text(cx, cy + 40, "TOO FAR AWAY", 14, RED, 0.5, Canvas.BOLD)
			end
		end
	end
	if s.emotes then
		local n = #s.emotes.list
		for i, id in s.emotes.list do
			local bx = cx + (i - (n + 1) / 2) * 150
			local on = i == s.emotes.index
			G:rect(bx - 71, HH * 0.7, 142, 30, if on then AMBER else INK, if on then 0.05 else 0.35)
			G:text(bx, HH * 0.7 + 15, i .. "  " .. Gear.ITEMS["emote:" .. id].name, 13, if on then INK else BONE, 0.5, Canvas.BOLD)
		end
	end
	if s.prompt then
		local wide = #s.prompt * 5.4 + 20
		G:rect(cx - wide, cy + 72, wide * 2, 32, INK, 0.3)
		G:text(cx, cy + 88, s.prompt, 19, if s.ride then AMBER else BONE, 0.5, Canvas.BOLD)
	end
	local cam = workspace.CurrentCamera.CFrame
	compass(W, 112, heading(cam.LookVector), BONE)
	local here = Modes.on(match:GetAttribute("Mode") or "", match:GetAttribute("Map"))
	scope(112, HH - 118, 82, cam.Position, heading(cam.LookVector), if here and here.arena then 110 else 1000, BONE)
end

-- the big moments: a reward for a streak, a new level
local function moments(W, HH)
	local now = os.clock()
	local starts = (match:GetAttribute("StartsAt") or 0) - workspace:GetServerTimeNow()
	if starts > -0.9 and starts < 20 then -- the countdown: everybody stands and looks
		local n = math.ceil(starts)
		if n ~= lastCount then
			lastCount = n
			Audio.ui(if n > 0 then "count" else "spawn", 0.7, if n > 0 then 1 else 1.3)
		end
		local t = if n > 0 then n - starts else -starts
		G:text(W / 2, HH * 0.36, if n > 0 then tostring(n) else "GO!", 84 * (1 + 0.5 * max(0, 1 - t * 5)), AMBER, 0.5, Canvas.HEAD, if n > 0 then clamp(t - 0.7, 0, 0.3) * 2 else clamp(-starts / 0.9, 0, 1))
		if n > 0 then
			G:text(W / 2, HH * 0.36 + 62, "GET READY", 20, BONE, 0.5, Canvas.HEAD)
		end
	end
	if #waiting > 0 and (not H.banner or now - H.banner[3] > 3.4) then
		local n = table.remove(waiting, 1)
		H.banner = { n[1], n[2], now, Quirks.about(0.12) }
	end
	local b = H.banner
	if b and now - b[3] < 4.5 then
		local t = now - b[3]
		local a = clamp(t - 3.8, 0, 0.7) / 0.7
		local grow = 1 + 0.6 * max(0, 1 - t * 5 * (b[4] or 1))
		local y = HH * (if Settings.touch then 0.45 else 0.33)
		G:text(W / 2, y, b[1], 30 * grow, AMBER, 0.5, Canvas.HEAD, a)
		G:text(W / 2, y + 28, b[2], 14, BONE, 0.5, Canvas.BOLD, a)
	end
	if level and now - level.t < 5 then
		local t = now - level.t
		local a = clamp((t - 4.2) / 0.8, 0, 1)
		local open = 1 - (1 - clamp(t / 0.35, 0, 1)) ^ 3
		local y = HH * 0.2
		G:rect(W / 2 - 240 * open, y - 34, 480 * open, 92, INK, 0.25 + a * 0.75)
		G:rect(W / 2 - 240 * open, y - 34, 480 * open, 4, AMBER, a)
		G:rect(W / 2 - 240 * open, y + 54, 480 * open, 4, AMBER, a)
		G:ring(W / 2, y + 10, 30 + t * 70, 3, AMBER, clamp(t / 1.4, 0, 1))
		if t > 0.2 then
			local k = 1 + max(0, 0.55 - t) * 2
			G:text(W / 2, y - 8, "LEVEL " .. level.n, 40 * k, AMBER, 0.5, Canvas.HEAD, a)
			local names = {}
			for _, key in level.new do
				if Gear.ITEMS[key] then
					table.insert(names, Gear.ITEMS[key].name)
				end
			end
			G:text(W / 2, y + 22, Progress.rank(level.n) .. "    +" .. level.pay .. " credits" .. (if level.tier then "    free vehicle unlock" else ""), 14, BONE, 0.5, Canvas.BOLD, a)
			if #names > 0 then
				G:text(W / 2, y + 41, "NEW: " .. table.concat(names, ", ", 1, min(#names, 3)), 13, GREEN, 0.5, Canvas.BOLD, a)
			end
		end
	end
end

local function overlay(W, HH)
	local now = os.clock()
	for i = #feed, 1, -1 do
		local f = feed[i]
		if now - f[7] > 8 then
			table.remove(feed, i)
		end
	end
	for i, f in feed do
		local y = (if Settings.touch then 100 else 30) + (i - 1) * 21
		local a = clamp((now - f[7] - 6.5) / 1.5, 0, 1)
		local x = W - 28
		local vt = f[3] .. f[6]
		G:text(x, y, vt, 13, relation(f[4]), 1, Canvas.MONO, a)
		local w1 = #vt * 7.9 + 12
		local mid = "[" .. f[5] .. "]"
		G:text(x - w1, y, mid, 12, DIM, 1, Canvas.MONO, a)
		if f[1] then
			G:text(x - w1 - #mid * 7.3 - 12, y, f[1], 13, relation(f[2]), 1, Canvas.MONO, a)
		end
	end
	for i = #notes, 1, -1 do
		if now - notes[i][3] > 3.4 then
			table.remove(notes, i)
		end
	end
	for i, n in notes do
		local a = clamp((now - n[3] - 2.4), 0, 1)
		G:text(W / 2 + 16, HH * 0.66 + (i - 1) * 22, n[2], 14, BONE, 0, Canvas.MONO, a)
		G:text(W / 2 + 4, HH * 0.66 + (i - 1) * 22, "+" .. n[1], 18, AMBER, 1, Canvas.BOLD, a)
	end
	for i = #toasts, 1, -1 do
		if now - toasts[i][2] > 4 then
			table.remove(toasts, i)
		end
	end
	for i, t in toasts do
		G:text(W / 2, HH * 0.24 + (i - 1) * 22, t[1], 15, AMBER, 0.5, Canvas.MONO, clamp(now - t[2] - 3, 0, 1))
	end
	for side, list in { alerts, crits } do
		for i = #list, 1, -1 do
			if now - list[i][3] > (if side == 1 then 5 else 3.4) then
				table.remove(list, i)
			end
		end
		for i, q in list do
			local a = clamp(now - q[3] - (if side == 1 then 4 else 2.4), 0, 1)
			local c = if side == 1 then (if q[2] then GREEN elseif q[4] then RED else AMBER) else (if q[4] then RED else BONE)
			if side == 1 then
				G:text(W / 2 - 200, HH * 0.6 + (i - 1) * 19, q[1], 13, c, 0.5, Canvas.BOLD, a)
			else
				G:text(W / 2 + 60, HH / 2 - 40 - (i - 1) * 19, q[1], 14, c, 0, Canvas.BOLD, a)
			end
		end
	end
	if subtitle and now - subT < 6.5 then
		local a = clamp(now - subT - 5.6, 0, 1)
		local n = floor((now - subT) * 46)
		local y = HH - 168
		G:text(W / 2, y - 18, subtitle[1], 11, AMBER, 0.5, Canvas.BOLD, a)
		G:text(W / 2, y, string.sub(subtitle[2], 1, n), 15, BONE, 0.5, Canvas.MONO, a)
	end
	if now - hitT < 0.32 then
		local cx, cy = W / 2, HH / 2
		local k = (now - hitT) / 0.32
		local c = if hitKill then RED elseif hitKind == "ricochet" then DIM elseif hitKind == "head" then AMBER else BONE
		local r0, r1 = 9 + k * 5, 18 + k * 6
		for a = 0, 3 do
			local t = math.pi / 4 + a * math.pi / 2
			G:line(cx + cos(t) * r0, cy + sin(t) * r0, cx + cos(t) * r1, cy + sin(t) * r1, if hitKill or hitKind == "head" then 3 else 2, c, k * k)
		end
		if hitKind == "ricochet" or hitKind == "shield" then
			G:text(cx, cy + 40, if hitKind == "shield" then "SPAWN PROTECTION" else "RICOCHET", 12, DIM, 0.5, Canvas.BOLD, k * k)
		end
	end
	if got and now - got.t < 1.9 and now >= got.t then
		local t = now - got.t
		local a = clamp((t - 1.5) / 0.4, 0, 1)
		local y = HH * 0.6
		local many = ({ "", "DOUBLE KILL", "TRIPLE KILL", "QUAD KILL" })[got.n] or got.n .. " IN A ROW"
		G:text(W / 2, y, (if got.what == "Infantry" then "ELIMINATED  " else "DESTROYED  ") .. got.name, 17 * (1 + 0.5 * max(0, 1 - t * 7)), BONE, 0.5, Canvas.HEAD, a)
		if got.head or got.n > 1 then
			G:text(W / 2, y + 21, (if got.head then "HEADSHOT" else "") .. (if got.head and got.n > 1 then "   " else "") .. many, 14, AMBER, 0.5, Canvas.BOLD, a)
		end
	end
	if hurtFrom and hurtT > 0.02 then
		local cam = workspace.CurrentCamera.CFrame
		local l = cam:PointToObjectSpace(hurtFrom)
		local a = math.atan2(l.X, -l.Z)
		local r = HH * 0.3
		for k = -3, 3 do
			local t = a + k * 0.05
			local t2 = t + 0.05
			G:line(W / 2 + sin(t) * r, HH / 2 - cos(t) * r, W / 2 + sin(t2) * r, HH / 2 - cos(t2) * r, 5, RED, 1 - hurtT * (1 - abs(k) / 5))
		end
	end
end

local HOW = {
	Hull = { "AIRCRAFT DESTROYED", "VEHICLE DESTROYED", "BOAT DESTROYED" },
	Impact = { "AIRCRAFT CRASHED", "VEHICLE WRECKED", "BOAT WRECKED" },
	Breakup = { "AIRCRAFT BROKE UP" },
	Fire = { "AIRCRAFT BURNED OUT", "VEHICLE BURNED OUT", "BOAT BURNED OUT" },
	Ammunition = { "AMMUNITION EXPLODED", "AMMUNITION EXPLODED", "AMMUNITION EXPLODED" },
	Crew = { "CREW KNOCKED OUT", "CREW KNOCKED OUT", "CREW KNOCKED OUT" },
	Sunk = { "BOAT SUNK", "VEHICLE FLOODED", "BOAT SUNK" },
}
-- called once per frame. mode: "vehicle" | "foot" | "none"
function H.update(dt: number, mode: string)
	local full = gui.AbsoluteSize
	k = math.clamp(if Settings.touch then math.min(full.X / 1000, full.Y / 520) else math.min(full.X / 1280, full.Y / 760), 0.55, 1.8) * Settings.get("hudScale")
	if scaler.Scale ~= k then
		scaler.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	local size = full / k
	local W, HH = size.X, size.Y
	hurtT = max(0, hurtT - dt * 0.9)
	hurt.BackgroundTransparency = 1 - hurtT * 0.45
	mask.Visible = false
	G:begin()
	if mode ~= "none" and W > 0 then
		score(W)
		local cam = workspace.CurrentCamera.CFrame.Position
		if mode == "vehicle" and Pilot.hud.view then
			local h = Pilot.hud
			local v = h.view
			objectives(W, HH, v.pos)
			contacts(W, HH, v, v.pos, v.d.air)
			if h.driver and not v.dead then
				if v.d.air then
					aircraft(W, HH, h)
				else
					ground(W, HH, h)
				end
				ropes(W, HH, h)
			elseif v.dead then
				local how = HOW[v.how or "Hull"] or HOW.Hull
				G:rect(W / 2 - 190, HH * 0.3 - 26, 380, 66, INK, 0.45)
				G:text(W / 2, HH * 0.3 - 6, how[if v.d.air then 1 elseif v.d.boat then 3 else 2] or how[1], 22, RED, 0.5, Canvas.BOLD)
				G:text(W / 2, HH * 0.3 + 22, "[" .. (if Settings.touch then "EXIT" else Controls.LABEL.Exit) .. "]  CONTINUE", 13, BONE, 0.5)
			else
				G:text(W / 2, HH - 40, string.format("%s  ·  PASSENGER   [%s] LEAVE   [%s] TAKE CONTROLS", v.d.name, if Settings.touch then "EXIT" else Controls.LABEL.Enter, if Settings.touch then "DRIVE" else Controls.LABEL.Seat), 14, BONE, 0.5)
				modules(W / 2, HH - 130, v, BONE)
			end
		elseif mode == "foot" and H.soldier then
			objectives(W, HH, cam)
			contacts(W, HH, nil, cam, false)
			rides(W, HH, cam)
			infantry(W, HH, H.soldier)
		end
		recon(W, HH, cam)
		if match:GetAttribute("Phase") == "Live" then
			meter(W, HH)
		end
		overlay(W, HH)
		moments(W, HH)
	end
	G:finish()
end

return H
