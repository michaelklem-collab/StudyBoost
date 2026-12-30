--!nonstrict
-- What is always on the screen: coins, level and materials at the top, the next step on the
-- left, the big buttons at the bottom, and short messages.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Config
local EconomyConfig = require(Config.EconomyConfig)
local CreatureConfig = require(Config.CreatureConfig)
local FusionConfig = require(Config.FusionConfig)
local W = require(Config.WorldConfig)
local EventConfig = require(Config.EventConfig)
local MutationConfig = require(Config.MutationConfig)
local client = script.Parent.Parent
local Audio = require(client.Audio)
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local World = require(client.WorldController)
local EventView = require(client.EventView)
local Rewards = require(script.Parent.RewardsUI)
local Find = require(script.Parent.FindUI)
local FindView = require(client.FindView)
local H: any = { open = nil } -- open(name) is set by the UIController
local gui, stage = Ui.screen("MainHUD", 10)
local _, over = Ui.screen("Messages", 90) -- above every window
local MID = Enum.TextXAlignment.Center
local make, at = Ui.make, Ui.at

-- top: coins, materials, level ---------------------------------------------------------------------
local top = make("Frame", { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = at(560, 84), Parent = stage })
local coins = Ui.frame({ Name = "Coins", Size = at(224, 44), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Parent = top }, 22, 3)
Ui.frame({ Position = at(5, 5), Size = at(34, 34), BackgroundColor3 = Ui.YELLOW, Parent = coins }, 17, 3)
Ui.text({ Text = "M", FontFace = Ui.HEAD, TextSize = 22, TextXAlignment = MID, Position = at(5, 7), Size = at(34, 32), Parent = coins })
local coinText = Ui.text({ Name = "N", Text = "0", FontFace = Ui.HEAD, TextSize = 27, TextColor3 = Ui.YELLOW, Position = at(48, 4), Size = at(110, 40), Parent = coins })
local rate = Ui.text({ Name = "Rate", Text = "", TextSize = 15, TextColor3 = Ui.GREEN, TextXAlignment = Enum.TextXAlignment.Right, Position = at(134, 0), Size = at(78, 44), Parent = coins })
local mats = {}
for i, m in EconomyConfig.MATERIALS do
	local f = Ui.frame({ Name = m, Position = at(232 + (i - 1) * 110, 0), Size = at(102, 44), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Parent = top }, 22, 3)
	Ui.frame({ Position = at(9, 10), Size = at(24, 24), Rotation = if m == "Goo" then 0 else 45, BackgroundColor3 = EconomyConfig.MATERIAL[m].Color, Parent = f }, if m == "Goo" then 12 else 5, 2)
	mats[m] = Ui.text({ Name = "N", Text = "0", TextSize = 21, Position = at(44, 0), Size = at(54, 44), Parent = f })
end
local bar = Ui.frame({ Name = "Level", Position = at(0, 52), Size = at(554, 24), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Parent = top }, 12, 3)
local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.BLUE, Parent = bar }, 12)
local levelText = Ui.text({ Text = "", TextSize = 15, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })
State.watch({ "Coins", "Income", "Level", "XP", "XPNeed", "Goo", "Spark", "Stardust" }, function()
	coinText.Text = State.short(State.get("Coins"))
	rate.Text = "+" .. State.short(State.get("Income")) .. "/s"
	for m, t in mats do
		t.Text = State.short(State.get(m))
	end
	local xp, need = State.get("XP"), math.max(1, State.get("XPNeed"))
	fill.Size = UDim2.fromScale(math.clamp(xp / need, 0, 1), 1)
	levelText.Text = "LEVEL " .. State.get("Level") .. "   " .. xp .. " / " .. need .. " XP"
end)

-- bottom: the big buttons -------------------------------------------------------------------------------
local BUTTONS = { { "Travel", "GO TO", Ui.BLUE }, { "Find", "PETS", Ui.RED:Lerp(Ui.PINK, 0.35) }, { "Collection", "BAG", Ui.ORANGE }, { "Fusion", "FUSION", Ui.PINK }, { "Encyclopedia", "INDEX", Ui.GREEN }, { "Rewards", "GIFTS", Ui.YELLOW:Lerp(Ui.ORANGE, 0.35) }, { "Settings", "MORE", Ui.SOFT } }
local small, big, tall = if Ui.touch then 96 else 104, if Ui.touch then 124 else 140, if Ui.touch then 56 else 60
local width = small * 6 + big + 10 * 6
local dock = make("Frame", { Name = "Dock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = at(width, tall + 14), Parent = stage })
local x = 0
for _, q in BUTTONS do
	local main = q[1] == "Fusion"
	local w = if main then big else small
	Ui.button({ Name = q[1], Position = at(x, if main then 0 else 14), Size = at(w, if main then tall + 14 else tall), TextSize = if main then 27 else 20, Parent = dock }, q[2], q[3], function()
		H.open(q[1])
	end)
	x += w + 10
end
local ready = Ui.chip(dock, small * 3 + 30 + big - 40, -8, 50, "", Ui.RED, 13)
ready.Parent.Visible = false
local gift = Ui.chip(dock, small * 5 + big + 50 - 20, 2, 28, "", Ui.RED, 14)
gift.Parent.Visible = false
local pets = Ui.chip(dock, small * 2 + 10 - 20, 2, 28, "", Ui.GREEN, 14)
pets.Parent.Visible = false

-- where to go -------------------------------------------------------------------------------------------
local menu = Ui.frame({ Name = "TravelMenu", Visible = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, -width / 2, 1, -tall - 24), Size = at(204, 290), BackgroundColor3 = Ui.PANEL, Parent = stage }, 18, 4)
for i, q in { { "Meadow", "MEME MEADOWS", Ui.GREEN }, { "Candy", "CANDY LAND", Ui.PINK:Lerp(Ui.WHITE, 0.25) }, { "Lab", "FUSION LAB", Ui.PINK }, { "Park", "MY PARK", Ui.ORANGE }, { "Hub", "PLAZA", Ui.BLUE } } do
	Ui.button({ Name = q[1], Position = at(12, 12 + (i - 1) * 54), Size = at(180, 48), TextSize = 18, Parent = menu }, q[2], q[3], function()
		menu.Visible = false
		World.travel(q[1])
	end)
end
function H.travelMenu(on: boolean?)
	menu.Visible = if on == nil then not menu.Visible else on
end

-- messages ------------------------------------------------------------------------------------------------
local notes: { any } = {}
function H.note(text: string, color: Color3?)
	local f = Ui.frame({ Name = "Note", AnchorPoint = Vector2.new(0.5, 0), Size = at(math.max(150, 44 + #text * 10.5), 36), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.08, Parent = over }, 18, 2)
	Ui.text({ Text = text, TextSize = 18, TextColor3 = color or Ui.WHITE, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), Parent = f })
	table.insert(notes, 1, f)
	if notes[5] then
		(table.remove(notes, 5) :: any):Destroy()
	end
	for i, n in notes do
		n.Position = UDim2.new(0.5, 0, 0, 142 + (i - 1) * 42)
	end
	task.delay(2.6, function()
		local i = table.find(notes, f)
		if i then
			table.remove(notes, i)
			f:Destroy()
		end
	end)
end
local veil = make("Frame", { Name = "Veil", BackgroundColor3 = Ui.DEEP, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100, Visible = false, Parent = over })
function H.fade(on: boolean)
	veil.Visible = true
	Ui.animate(veil, 0.24, function(k)
		veil.BackgroundTransparency = if on then 1 - k else k
	end, function()
		veil.Visible = on
	end)
end

-- a new friend: a card that comes in from the side ------------------------------------------------------------
local cardTurn = 0
function H.reveal(res)
	local info = CreatureConfig[res.id]
	local color = CreatureConfig.COLOR[info.Rarity]
	cardTurn += 1
	local mine = cardTurn
	local old = stage:FindFirstChild("Friend")
	if old then
		old:Destroy()
	end
	local f = Ui.frame({ Name = "Friend", AnchorPoint = Vector2.new(1, 0.5), Size = at(270, 238), BackgroundColor3 = color, Parent = stage }, 20, 4)
	Ui.frame({ Position = at(8, 8), Size = at(254, 144), BackgroundColor3 = color:Lerp(Ui.WHITE, 0.6), Parent = f }, 14)
	local v = Preview.new({ Position = at(40, 4), Size = at(190, 150), Parent = f }, { alive = true })
	v.set(res.id, false, res.skin)
	v.nextAct = 1.2
	local full = MutationConfig.title(info.Name, res.skin)
	Ui.text({ Text = full, FontFace = Ui.HEAD, TextSize = if #full > 16 then 21 else 27, TextXAlignment = MID, Position = at(0, 156), Size = at(270, 30), Parent = f })
	Ui.text({ Text = info.Rarity .. "  •  +" .. info.Coins .. "/s  •  +" .. res.xp .. " XP", TextSize = 16, TextXAlignment = MID, Position = at(0, 186), Size = at(270, 20), Parent = f, outline = true })
	Ui.text({ Text = if res.new then "New in your index!" else "It is in your bag.", TextSize = 16, TextColor3 = if res.new then Ui.YELLOW else Ui.WHITE, TextXAlignment = MID, Position = at(0, 207), Size = at(270, 20), Parent = f, outline = true })
	if res.new then
		Ui.chip(f, -14, -10, 66, "NEW!", Ui.RED, 18)
	end
	if res.skin then
		Ui.chip(f, 160, -10, 118, "SHINY!", MutationConfig[res.skin].Color, 18)
	end
	Audio.fanfare(CreatureConfig.RANK[info.Rarity] + (if res.new then 3 else 1))
	Ui.animate(f, 0.4, function(k)
		f.Position = UDim2.new(1, 290 - 306 * k, 0.5, -20)
	end, nil, true)
	H.extra(res)
	task.delay(if res.new then 4 else 2.4, function()
		if cardTurn == mine and f.Parent then
			f:Destroy()
		end
	end)
end
-- level ups and encyclopedia rewards, wherever they came from
function H.extra(res)
	if res.level then
		H.note("LEVEL " .. res.level .. "!  +" .. State.short(EconomyConfig.levelPay(res.level)) .. " Meme Coins", Ui.BLUE)
	end
	if res.bonus then
		H.note("First " .. MutationConfig.title(CreatureConfig[res.id].Name, res.skin) .. "!  +" .. State.short(res.bonus) .. " Meme Coins", MutationConfig[res.skin].Color)
	end
	if res.miles then
		H.note(res.miles.at .. " kinds discovered!  +" .. State.short(res.miles.Coins) .. " coins, +" .. res.miles.Stardust .. " Stardust", Ui.PINK)
	end
end

-- what a quest, a gift, a star or a giant paid
function H.gain(res)
	local out = {}
	if (res.Coins or 0) > 0 then
		table.insert(out, "+" .. State.short(res.Coins) .. " coins")
	end
	for _, m in EconomyConfig.MATERIALS do
		if res[m] then
			table.insert(out, "+" .. res[m] .. " " .. EconomyConfig.MATERIAL[m].Name)
		end
	end
	if #out > 0 then
		H.note(table.concat(out, "   "), Ui.YELLOW)
	end
	if res.egg ~= nil then
		H.note(if res.egg then "You won a STAR EGG! Walk to hatch it." else "You won a Star Egg, but you already carry 3 eggs.", if res.egg then Ui.PINK else Ui.ORANGE)
	end
	H.extra(res)
end

-- riding ----------------------------------------------------------------------------------------------------
local me = game:GetService("Players").LocalPlayer
local rideButton = Ui.button({ Name = "Ride", Visible = false, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, width / 2, 1, -tall - 28), Size = at(small, 50), TextSize = 21, Parent = stage }, "RIDE", Ui.BLUE, function()
	H.ride()
end)
function H.ride()
	local ok, why = State.ask("Ride", me:GetAttribute("Riding") ~= true)
	if ok then
		Audio.play("bounce", 1.2, 0.6)
	else
		Audio.play("no")
		H.note(why, Ui.RED)
	end
end
local sitting: any = nil
State.watch({ "Buddy", "Riding" }, function()
	local on = me:GetAttribute("Riding") == true
	rideButton.Visible = me:GetAttribute("Buddy") ~= nil
	Ui.setButton(rideButton, if on then "GET OFF" else "RIDE", if on then Ui.SOFT else Ui.BLUE)
	-- sit down on it, with the animation every character brings along
	if sitting then
		sitting:Stop()
		sitting = nil
	end
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local anim = char and char:FindFirstChild("Animate")
	local sit = anim and anim:FindFirstChild("sit")
	local a = sit and sit:FindFirstChildOfClass("Animation")
	local player_ = hum and hum:FindFirstChildOfClass("Animator")
	if on and a and player_ then
		local ran, track = pcall(player_.LoadAnimation, player_, a)
		if ran then
			track.Priority, track.Looped = Enum.AnimationPriority.Action, true
			track:Play()
			sitting = track
		end
	end
end)

-- what is going on, and what comes next --------------------------------------------------------------------------
local news = Ui.frame({ Name = "News", Position = at(16, if Ui.touch then 188 else 198), Size = at(250, 104), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Parent = stage }, 16, 3)
local newsTitle = Ui.text({ Name = "Title", Text = "", FontFace = Ui.HEAD, TextSize = 19, Position = at(14, 8), Size = at(222, 20), Parent = news })
local newsText = Ui.text({ Name = "What", Text = "", TextSize = 15, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, 30), Size = at(224, 36), Parent = news })
local join = Ui.button({ Name = "Join", Position = at(130, 64), Size = at(108, 34), TextSize = 17, Parent = news }, "JOIN", Ui.GREEN, function()
	local e = EventConfig.now()
	if e then
		World.travel(if e.Id == "Glitch" then "Meadow" elseif e.Id == "Festival" then "Lab" else "Arena")
	end
end)
local newsTime = Ui.text({ Name = "Time", Text = "", FontFace = Ui.HEAD, TextSize = 22, TextColor3 = Ui.YELLOW, Position = at(14, 68), Size = at(110, 28), Parent = news })
local function clock(s: number): string
	return string.format("%d:%02d", s // 60, s % 60)
end
local function showNews()
	local e = EventConfig.now()
	local next_ = EventConfig[game:GetService("ReplicatedStorage").Event:GetAttribute("NextId") or ""]
	news.Visible = not H.quiet and (e ~= nil or next_ ~= nil)
	news.Size = at(250, if e then 104 else 62)
	news.BackgroundColor3 = if e then e.Color:Lerp(Ui.INK, 0.35) else Ui.INK
	join.Visible, newsText.Visible = e ~= nil, e ~= nil
	if e then
		newsTitle.Text, newsTitle.TextColor3, newsText.Text, newsTime.Text = e.Name, Ui.YELLOW, e.Text, clock(EventView.left())
		newsTime.Position = at(14, 68)
	elseif next_ then
		newsTitle.Text, newsTitle.TextColor3, newsTime.Text = next_.Name, next_.Color:Lerp(Ui.WHITE, 0.3), "in " .. clock(EventView.untilNext())
		newsTime.Position = at(14, 28)
	end
	local n = Rewards.waiting()
	gift.Parent.Visible, gift.Text = n > 0, tostring(n)
	local p = Find.waiting()
	pets.Parent.Visible, pets.Text = p > 0, tostring(p)
end

-- the next step: worked out from what the player already has -----------------------------------------------------
local step = Ui.frame({ Name = "NextStep", Position = at(16, if Ui.touch then 100 else 110), Size = at(250, 78), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Parent = stage }, 16, 3)
Ui.text({ Name = "Title", Text = "NEXT STEP", FontFace = Ui.HEAD, TextSize = 19, TextColor3 = Ui.YELLOW, Position = at(14, 8), Size = at(220, 20), Parent = step })
local stepText = Ui.text({ Name = "Text", Text = "Loading your park...", TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, 31), Size = at(224, 42), Parent = step })

-- the first pair in the bag that makes something, or what would be needed for the closest one
function H.pair(level: number?)
	local first = {}
	for _, c in State.bag() do
		if not c.lock and not first[c.id] then
			first[c.id] = c
		end
	end
	for _, r in FusionConfig.LIST do
		if first[r.InputCreatureA] and first[r.InputCreatureB] and r.RequiredLevel <= (level or 999) then
			return r, first[r.InputCreatureA], first[r.InputCreatureB]
		end
	end
	return nil
end
local function missing(r): string?
	for m, n in r.RequiredMaterials do
		if State.get(m) < n then
			return m
		end
	end
	return nil
end
function H.canFuse(r): boolean
	return State.get("Level") >= r.RequiredLevel and State.get("Coins") >= EventConfig.cost(r) and not missing(r)
end
local PORTAL, LAB = W.PORTALS.Meadow.Position + Vector3.new(0, 14, 0), W.LAB.Position + Vector3.new(0, 10, 20)
function H.nest(): Vector3? -- the closest nest with an egg in it
	local char = game:GetService("Players").LocalPlayer.Character
	local r = char and char.PrimaryPart
	local best, far
	for i, n in W.NESTS do
		local d = if r then (r.Position - n.at).Magnitude else 0
		if FindView.nestWait(i) == 0 and n.world == "Meadow" and (not best or d < far) then
			best, far = n.at + Vector3.new(0, 12, 0), d
		end
	end
	return best
end
local function nextStep(d): (string?, Vector3?)
	local plot = W.PLOTS[State.get("Plot")]
	local bank = plot and (plot * W.BANK).Position + Vector3.new(0, 17, 0)
	local away = World.world() ~= nil
	local r = H.pair(State.get("Level"))
	if d.stats.caught == 0 then
		return if away then "Walk up to a creature and hold E to make friends." else "Walk into the portal to Meme Meadows.", if away then nil else PORTAL
	elseif Find.waiting() > 0 then
		return "Something is waiting for you! Open PETS.", nil
	elseif d.stats.fused == 0 then
		if not r then
			return "Make more friends. Try to get a Captain Biscuit and a Toasty Tim!", if away then nil else PORTAL
		elseif missing(r) then
			return "Collect the glowing balls. You need " .. r.RequiredMaterials[missing(r)] .. " " .. EconomyConfig.MATERIAL[missing(r)].Name .. ".", if away then nil else PORTAL
		end
		return "You have a pair! Press FUSION and make a new creature.", if away then nil else LAB
	elseif State.count(d.spots) == 0 then
		return "Open your BAG and put a creature in your park. It earns coins!", nil
	elseif d.stats.earned == 0 then
		return "Go to your park and empty the piggy bank.", bank
	elseif State.count(d.spots) < math.min(d.slots, State.count(d.creatures)) then
		return "There is room in your park. Put more creatures there!", nil
	elseif r and H.canFuse(r) then
		return "You can make " .. (if d.recipes[r.RecipeId] then CreatureConfig[r.OutputCreature].Name else "something new") .. ". Go to the lab!", if away then nil else LAB
	elseif d.stats.hatched == 0 and #d.eggs == 0 then
		return "Find an egg! There are nests in Meme Meadows.", if away then H.nest() else PORTAL
	elseif d.stats.fished == 0 then
		return "Go fishing! There is a pier at the lake in Meme Meadows.", if away then W.WORLDS.Meadow.PIER_AT + Vector3.new(0, 8, 0) else PORTAL
	elseif d.stats.bought == 0 and State.get("Coins") >= 200 then
		return "Look at the CATWALK on the plaza. You can buy creatures there!", if away then nil else W.CATWALK + Vector3.new(0, 14, 0)
	elseif d.buddy == "" then
		return "Choose a BUDDY in your bag. You can ride it!", nil
	elseif d.stats.races == 0 then
		return "Win a race! The start is close to where you arrive in the Meadows.", if away then W.WORLDS.Meadow.RACE.gates[1] + Vector3.new(0, 24, 0) else PORTAL
	elseif EconomyConfig.EXPAND[d.slots] and State.get("Coins") >= EconomyConfig.EXPAND[d.slots] then
		return "You can afford a bigger park. See your BAG.", nil
	elseif State.count(d.seen) < #CreatureConfig.LIST then
		return "Discover all " .. #CreatureConfig.LIST .. " creatures. You know " .. State.count(d.seen) .. ".", nil
	end
	return nil, nil
end
function H.refresh()
	local d = State.data
	if not d then
		return
	end
	local text, where = nextStep(d)
	step.Visible = text ~= nil and not H.quiet
	showNews()
	stepText.Text = if Ui.touch then string.gsub(text or "", "hold E", "hold the button") else text or ""
	World.point(where)
	local r = H.pair()
	ready.Parent.Visible = r ~= nil and H.canFuse(r)
	ready.Text = "READY"
end
State.onChange(H.refresh)
task.spawn(function()
	while true do
		task.wait(1)
		H.refresh()
	end
end)
-- a visit that cannot be saved is said out loud
State.onChange(function(d)
	local b = stage:FindFirstChild("NotSaved")
	if d.temp and not b then
		b = Ui.frame({ Name = "NotSaved", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = at(620, 34), BackgroundColor3 = Ui.RED, ZIndex = 20, Parent = stage }, 10, 3)
		Ui.text({ Text = "Your saved game could not be loaded. This visit is NOT saved. Please rejoin.", TextSize = 16, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = b, outline = true })
	end
end)
-- a window is open: only the numbers at the top stay. "all" also hides those
function H.setQuiet(on: boolean, all: boolean?)
	H.quiet = on
	dock.Visible = not on
	rideButton.Visible = not on and me:GetAttribute("Buddy") ~= nil
	gui.Enabled = not all
	H.refresh()
end
H.gui, H.stage = gui, stage

return H
