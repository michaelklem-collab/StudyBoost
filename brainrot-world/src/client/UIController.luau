--!nonstrict
-- Which window is open. Only one at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local W = require(ReplicatedStorage.Config.WorldConfig)
local Audio = require(script.Parent.Audio)
local World = require(script.Parent.WorldController)
local Hud = require(script.Parent.UI.MainHUD)
local Collection = require(script.Parent.UI.CollectionUI)
local Encyclopedia = require(script.Parent.UI.EncyclopediaUI)
local Fusion = require(script.Parent.UI.FusionUI)
local Settings = require(script.Parent.UI.SettingsUI)
local Rewards = require(script.Parent.UI.RewardsUI)
local Find = require(script.Parent.UI.FindUI)
local FindView = require(script.Parent.FindView)
local EventView = require(script.Parent.EventView)
local RaceView = require(script.Parent.RaceView)
local C = {}
local function quiet()
	local any = false
	for _, w in { Collection.win, Encyclopedia.win, Settings.win, Rewards.win, Find.win } do
		any = any or w.isOpen
	end
	Hud.setQuiet(any or Fusion.isOpen(), Fusion.isOpen())
end
local windows = { Collection = Collection.win, Encyclopedia = Encyclopedia.win, Settings = Settings.win, Rewards = Rewards.win, Find = Find.win }

function C.closeAll(except: string?)
	for name, w in windows do
		if name ~= except then
			w.close()
		end
	end
	Hud.travelMenu(false)
	if except ~= "Fusion" then
		Fusion.close()
	end
end
-- the machine only works at the machine, so the button takes you there
function C.fusion(first: string?)
	C.closeAll("Fusion")
	local char = Players.LocalPlayer.Character
	local r = char and char.PrimaryPart
	if not r or (r.Position - W.LAB.Position).Magnitude > W.LAB_RANGE - 6 then
		if not World.travel("Lab") then
			return
		end
	end
	Audio.play("open")
	Fusion.open(first)
end
function C.toggle(name: string)
	if name == "Travel" then
		local was = Hud.stage.TravelMenu.Visible
		C.closeAll()
		Hud.travelMenu(not was)
	elseif name == "Fusion" then
		if Fusion.isOpen() then
			Fusion.close()
		else
			C.fusion()
		end
	else
		local w = windows[name]
		local was = w.isOpen
		C.closeAll()
		if not was then
			Audio.play("open")
			w.open()
		end
	end
end

function C.start()
	Hud.open = C.toggle
	Collection.fuse = C.fusion
	World.openFusion = C.fusion
	World.reveal, World.fade = Hud.reveal, Hud.fade
	Fusion.extra, RaceView.extra = Hud.extra, Hud.extra
	Rewards.gain, EventView.gain, Rewards.reveal = Hud.gain, Hud.gain, Hud.reveal
	Find.reveal, Find.travel = Hud.reveal, World.travel
	FindView.reveal, FindView.gain = Hud.reveal, Hud.gain
	Fusion.onOpen, Fusion.onClose = quiet, quiet
	for _, w in windows do
		local show = w.onOpen
		w.onOpen = function()
			quiet()
			if show then
				show()
			end
		end
		w.onClose = quiet
	end
	for _, m in { World, Collection, Fusion, Settings, Rewards, EventView, RaceView, Find, FindView } do
		m.note = Hud.note
	end
end

return C
