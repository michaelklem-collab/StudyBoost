--!nonstrict
-- The race on this screen: hoops to run through, the clock, and the medal at the end. The server
-- keeps its own time and has the last word.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local RewardConfig = require(ReplicatedStorage.Config.RewardConfig)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local R: any = { note = nil, extra = nil, target = nil }
local player = Players.LocalPlayer
local V3, CF = Vector3.new, CFrame.new
local at = Ui.at
local MID = Enum.TextXAlignment.Center

local _, stage = Ui.screen("RaceUI", 12)
local clock = Ui.frame({ Name = "Clock", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = at(330, 46), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.1, Parent = stage }, 23, 3)
local timeText = Ui.text({ Name = "Time", Text = "0:00.0", FontFace = Ui.HEAD, TextSize = 28, TextColor3 = Ui.YELLOW, Position = at(20, 3), Size = at(130, 42), Parent = clock })
local gateText = Ui.text({ Name = "Gate", Text = "", TextSize = 17, Position = at(140, 0), Size = at(100, 46), Parent = clock })
Ui.button({ Name = "Stop", Position = at(240, 5), Size = at(80, 34), TextSize = 15, Parent = clock }, "STOP", Ui.RED, function()
	R.stop("The race is over.")
end)

function R.time(s: number): string
	return string.format("%d:%04.1f", s // 60, s % 60)
end

local run: any = nil
local hoops = {}
local N = 18
local function hoop(i: number)
	local h = { parts = {}, cfs = {} }
	for k = 1, N do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Size = V3(2 * math.pi * W.GATE_R / N * 1.08, 1.3, 1.3)
		p.Color = if i == 1 then (if k % 2 == 0 then Ui.YELLOW else Ui.PINK) else Ui.WHITE
		p.Transparency = if i == 1 then 0 else 0.55
		p.Name = "Hoop"
		h.parts[k] = p
	end
	return h
end
local folder
local function place(h, g, i: number, turn: number)
	local p = g[i]
	local q = g[i - 1]
	local cf = CFrame.lookAt(p + V3(0, W.GATE_R - 1.5, 0), V3(q.X, p.Y + W.GATE_R - 1.5, q.Z))
	for k = 1, N do
		h.cfs[k] = cf * CFrame.Angles(0, 0, k / N * 2 * math.pi + turn) * CF(0, W.GATE_R, 0)
	end
	workspace:BulkMoveTo(h.parts, h.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function R.stop(why: string?)
	if run then
		run = nil
		clock.Visible = false
		R.target = nil
		if folder then
			folder:Destroy()
			folder = nil
		end
		if why then
			R.note(why, Ui.RED)
		end
	end
end
function R.begin(id: string)
	if run then
		R.stop()
	end
	local ok, res = State.ask("RaceStart", id)
	if not ok then
		Audio.play("no")
		R.note(res, Ui.RED)
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Race"
	for i = 1, 2 do
		hoops[i] = hoop(i)
		for _, p in hoops[i].parts do
			p.Parent = folder
		end
	end
	folder.Parent = workspace
	run = { gates = W.WORLDS[id].RACE.gates, next = 2, t0 = os.clock(), asked = 0 }
	clock.Visible = true
	Audio.fanfare(4)
	R.note("GO! GO! GO!", Ui.GREEN)
	if res.best then
		R.note("Your best time: " .. R.time(res.best / 1000), Ui.WHITE)
	end
end
local function finish(res)
	R.stop()
	local color = Ui.BLUE
	for _, m in RewardConfig.MEDALS do
		if m.Id == res.medal then
			color = m.Color
		end
	end
	Audio.fanfare(if res.medal == "Gold" then 10 elseif res.medal then 7 else 4)
	local f = Ui.frame({ Name = "Finish", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = at(420, 200), BackgroundColor3 = color, Parent = stage }, 24, 5)
	Ui.text({ Text = if res.medal then string.upper(res.medal) .. " MEDAL!" else "FINISHED!", FontFace = Ui.HEAD, TextSize = 44, TextXAlignment = MID, Position = at(0, 18), Size = at(420, 50), Parent = f })
	Ui.text({ Text = R.time(res.ms / 1000) .. (if res.best then "   New record!" else ""), TextSize = 28, TextXAlignment = MID, Position = at(0, 76), Size = at(420, 36), Parent = f, outline = true })
	Ui.text({ Text = "+" .. State.short(res.Coins) .. " Meme Coins   +" .. res.xp .. " XP", TextSize = 21, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Position = at(0, 116), Size = at(420, 28), Parent = f, outline = true })
	Ui.text({ Text = if res.medal == "Gold" then "Nobody can catch you!" else "Ride a rarer buddy to be faster.", TextSize = 17, TextXAlignment = MID, Position = at(0, 152), Size = at(420, 24), Parent = f, outline = true })
	Ui.animate(f, 0.4, function(k)
		f.Position = UDim2.new(0.5, 0, 0.4, (1 - k) * -120)
	end, nil, true)
	R.extra(res)
	task.delay(4.5, function()
		f:Destroy()
	end)
end

function R.start()
	local turn = 0
	RunService.Heartbeat:Connect(function(dt)
		local r = run
		if not r then
			return
		end
		turn += dt
		local g = r.gates
		local t = os.clock() - r.t0
		timeText.Text = R.time(t)
		gateText.Text = "GATE " .. (r.next - 1) .. "/" .. (#g - 1)
		if t > RewardConfig.RACE_TIME then
			R.stop("Out of time. Try again!")
			return
		end
		place(hoops[1], g, r.next, turn)
		if g[r.next + 1] then
			place(hoops[2], g, r.next + 1, 0)
		end
		R.target = g[r.next] + V3(0, W.GATE_R * 2 + 4, 0)
		local char = player.Character
		local root = char and char.PrimaryPart
		if not root then
			return
		end
		local d = root.Position - g[r.next]
		if d.Magnitude > 1500 then
			R.stop("You left the race.")
		elseif not r.waiting and os.clock() > r.asked and (d * V3(1, 0, 1)).Magnitude < W.GATE_R + 1 and d.Y > -8 and d.Y < 45 then
			r.waiting = true
			task.spawn(function()
				local i = r.next
				local ok, res = State.ask("Gate", i)
				r.waiting = false
				if run ~= r then
					return
				elseif not ok then
					r.asked = os.clock() + 0.5
					if res == "Out of time." then
						R.stop("Out of time. Try again!")
					end
				elseif res.next then
					r.next = res.next
					Audio.play("coin", 0.7 + i * 0.06)
				else
					finish(res)
				end
			end)
		end
	end)
end
function R.running(): boolean
	return run ~= nil
end

return R
