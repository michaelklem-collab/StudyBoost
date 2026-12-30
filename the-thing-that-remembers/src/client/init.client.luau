--!nonstrict
-- THE THING THAT REMEMBERS, client.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local U = require(script.State)
local Audio = require(script.AudioController)
local Camera = require(script.CameraController)
local Torch = require(script.FlashlightController)
local World = require(script.WorldController)
local Remnant = require(script.RemnantView)
local Effects = require(script.HorrorEffects)
local K = require(script.Ui.Kit)
local HUD = require(script.Ui.GameplayHUD)
local Interaction = require(script.InteractionController)
local Dialogue = require(script.Ui.DialogueUI)
require(script.Ui.DocumentViewer)
local Bag = require(script.Ui.InventoryUI)
local Settings = require(script.Ui.SettingsMenu)
local Ending = require(script.Ui.EndingScreen)
local Menu = require(script.Ui.MainMenu)
local Film = require(script.CutPlayer)
local Figure = require(Shared.World.Figure)
local Chapters = require(Shared.Story.Chapters)
local ShopData = require(Shared.ShopData)

pcall(function()
	SoundService.ListenerLocation = Enum.ListenerLocation.Camera
end)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
end)
K.click = function()
	Audio.play("tick", nil, 0.6)
end
Effects.light("night")

-- pause ----------------------------------------------------------------------------------------------
local pgui = K.screen("Pause", 46)
local pause = K.sheet(pgui, "pause", "PAUSED", 440, 430)
local plist = K.new("Frame", { Position = UDim2.fromOffset(26, 80), Size = UDim2.new(1, -52, 1, -100), BackgroundTransparency = 1, Parent = pause })
K.list(plist, 8)
for i, q in {
	{ "GO ON", K.close },
	{ "BAG AND DOCUMENTS", Bag.open },
	{ "SETTINGS", function()
		Settings.open("pause")
	end },
	{ "I AM STUCK (LAST SAFE PLACE)", function()
		K.close()
		if not U.ask("stuck") then
			HUD.toast("Not now.")
		end
	end },
	{ "LEAVE TO THE MENU", function()
		K.close()
		U.ask("leave")
	end },
} do
	K.button(plist, q[1], 17, if i == 5 then "red" else "box", q[2], { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 48) })
end
U.on("window", function(name)
	if U.mode == "play" then
		if name == "bag" then
			Bag.open()
		else
			K.open("pause")
		end
	end
end)
U.on("modal", function(name) -- the world waits for somebody who is alone
	if U.mode == "play" then
		U.send("pause", name ~= nil and name ~= "cams")
	end
end)

-- what the server tells -------------------------------------------------------------------------------
U.remotes.Tell.OnClientEvent:Connect(function(what, ...)
	U.fire(what, ...)
end)
local first = true
U.on("profile", function(data)
	U.data = data
	if first then
		first = false
		for k, v in data.prefs do
			U.prefs[k] = v
		end
	end
end)
U.on("sound", function(name, at)
	Audio.play(name, at)
end)
U.on("turn", Camera.turn)
U.on("lever", function(model, secs)
	local h, n = model and model:FindFirstChild("Handle", true), model and model:FindFirstChild("Knob", true)
	local bulb = model and model:FindFirstChild("Bulb", true)
	if h and n and bulb and not h:GetAttribute("Down") then
		h:SetAttribute("Down", true)
		local a, c = h.CFrame, n.CFrame
		h.CFrame *= CFrame.new(0, -1, 0)
		n.CFrame *= CFrame.new(0, -1.9, 0)
		bulb.Color = K.rgb(0x7fd39a)
		task.delay(secs, function()
			if h.Parent then
				h.CFrame, n.CFrame = a, c
				bulb.Color = K.rgb(0x3a1410)
				h:SetAttribute("Down", nil)
			end
		end)
	end
end)
local function play() -- the camera goes back into the player's head
	Menu.hide()
	U.mode = "play"
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Camera.style = nil
	Effects.light("night")
	Effects.fade(0, 1.2)
	U.fire("modal", U.modal)
end
local prepared = 0
-- the spoken lines of a chapter in the order of the story
local function order(n, from)
	local def = Chapters[n]
	if not def then
		return
	end
	local function fx(list)
		for _, e in list or {} do
			if e[1] == "talk" then
				Audio.prepare(e[2], n)
			elseif e[1] == "cut" then
				Audio.prepare(Film.lines(e[2]), n)
			end
		end
	end
	for i, s in def.steps do
		if i >= from then
			fx(s.first)
			for _, id in if type(s.done) == "string" then { s.done } elseif s.done.reach then {} else s.done do
				for _, t in def.things do
					if t.id == id then
						fx(t.fx)
					end
				end
			end
			fx(s.fx)
		end
	end
end
local function voices(n, from)
	if prepared ~= n then
		prepared = n
		Audio.forget(n)
		order(n, from)
		Audio.prepare(Effects.PIPES, 0)
		Audio.prepare(Effects.CALLS, 0)
		Audio.after(function()
			order(n + 1, 1)
		end)
	end
end
U.on("title", function(n)
	Film.stop()
	Remnant.clear()
	Effects.hunt = false
	Camera.crouch = false
	if U.session:GetAttribute("Cut") == nil then
		Effects.black(1)
		play()
	end
	voices(n, U.session:GetAttribute("Step") or 1)
end)
-- in the menu the voices of the chapter that CONTINUE leads to are ordered already
task.spawn(function()
	while not U.data do
		task.wait(0.5)
	end
	if prepared == 0 then
		voices(math.max(1, U.data.chapter), math.max(1, U.data.step))
	end
end)
local function cut()
	local id = U.session:GetAttribute("Cut")
	if id and U.me:GetAttribute("Playing") then
		Remnant.clear()
		local at = workspace:GetServerTimeNow() - (U.session:GetAttribute("CutAt") or 0)
		task.spawn(Film.play, id, if at > 2 then at else 0, false)
	elseif not id and Film.running and not Film.own then
		Film.stop()
		if U.me:GetAttribute("Playing") and U.mode == "cut" then
			Effects.black(1)
			play()
		end
	end
end
U.session:GetAttributeChangedSignal("Cut"):Connect(cut)
U.on("filmdone", function() -- the film is over a moment before the server goes on
	if U.mode == "cut" then
		Effects.black(1)
		if U.session:GetAttribute("Cut") == nil or Film.own then
			play()
		end
	end
end)
U.on("taken", function()
	Remnant.clear()
	Effects.hunt = false
	Film.play("taken", 0, true)
end)
local credits
U.on("credits", function(id)
	credits = id
end)
U.on("menu", function(done)
	Film.stop()
	Remnant.clear()
	Effects.hunt = false
	K.close()
	if credits and not done then
		local id = credits
		credits = nil
		task.spawn(Ending.play, id)
		return
	end
	Menu.show()
end)

-- names over the others: only for those who chose a tag, and only close by
local tags = {}
local function badges()
	for _, p in Players:GetPlayers() do
		local head = p ~= U.me and p.Character and p.Character:FindFirstChild("Head")
		local i = ShopData.ITEM[p:GetAttribute("Badge") or ""]
		if head and (not tags[p] or tags[p].Parent ~= head) then
			local g = K.new("BillboardGui", { Name = "Tag", Size = UDim2.fromOffset(200, 40), StudsOffset = Vector3.new(0, 1.9, 0), MaxDistance = 36, Parent = head })
			K.new("TextLabel", { Name = "T", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.TYPE, TextSize = 14, TextColor3 = K.BONE, TextStrokeTransparency = 0.6, Parent = g })
			tags[p] = g
		end
		if head and tags[p] then
			tags[p].T.Text = p.DisplayName .. (if i and i.tag then "\n" .. i.tag else "")
		end
	end
end

Figure.loadAvatar(U.me)
local slow = 0
RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	Camera.update(dt)
	Torch.update(dt)
	World.update(dt)
	Remnant.update(dt)
	Effects.update(dt)
	Menu.update(dt)
	HUD.update(dt)
	Interaction.update()
	Audio.update(dt)
	Audio.voices()
	slow += dt
	if slow > 1 then
		slow = 0
		badges()
	end
end)
_ = Dialogue
Menu.show()
U.ask("hello")
if not U.data then -- it may have been sent before we were listening
	task.spawn(function()
		while not U.data do
			task.wait(1)
			U.ask("hello")
		end
	end)
end
