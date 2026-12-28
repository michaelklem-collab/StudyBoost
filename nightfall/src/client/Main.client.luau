--!strict
-- Boots the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Client = script.Parent
local State = require(Client.State)
local Audio = require(Client.Audio)
local Feel = require(Client.Feel)
local Scenes = require(Client.Scenes)
local Ui = Client.Ui
local Kit = require(Ui.Kit)
local Hud = require(Ui.Hud)
local Panels = require(Ui.Panels)
local Menu = require(Ui.Menu)
local Shop = require(Ui.Shop)
local World = Client.World
local Rooms = require(World.Rooms)
local Lights = require(World.Lights)
local Doors = require(World.Doors)
local Creatures = require(World.Creatures)
local Scenery = require(World.Scenery)
local Interact = require(World.Interact)
local Names = require(World.Names)
local Guns = require(World.Guns)
local Halt = require(World.Halt)
local Scares = require(World.Scares)

for _, name in { "PlayerList", "Health", "Backpack", "EmotesMenu" } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled((Enum.CoreGuiType :: any)[name], false)
	end)
end

Kit.start()
State.start()
Audio.start()
Rooms.start()
Lights.start()
Doors.start()
Scenery.start()
Creatures.start()
Hud.start()
Interact.start()
Names.start()
Feel.start()
Panels.start()
Scares.start()
Guns.start()
Halt.start()
Shop.start()
Scenes.start()
Menu.start()

-- The title the first time; after a night down there, straight back into the lobby.
local function home(title: boolean)
	Scenery.era("now")
	Scenery.mood("layby", 0)
	State.set("menu", title)
	Hud.black(0, 1.5)
end

local function canReset(on: boolean)
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", on)
	end)
end

Net.event("Run").OnClientEvent:Connect(function(info)
	Panels.close()
	Panels.hide(nil)
	Scares.reset()
	if info.phase == "start" then
		State.set("run", info)
		State.set("menu", false)
		canReset(false)
		Scenery.era(info.era)
		Scenery.mood(if info.era == "97" then "night" else info.bed, 0)
		Audio.bed(info.bed)
		Scenes.chapter(info)
	else
		State.set("run", nil)
		canReset(true)
		-- An ending plays out first, then the menu.
		while Scenes.playing do
			task.wait(0.1)
		end
		if State.run == nil then
			Scenes.stop()
			home(false)
		end
	end
end)
Net.event("Result").OnClientEvent:Connect(function(data)
	Panels.close()
	Scenes.result(data)
end)
Net.event("Ending").OnClientEvent:Connect(function(id, data)
	Panels.close()
	Scenes.ending(id, data)
end)
State.changed:connect(function(what: string)
	if what == "menu" and not State.run then
		Audio.bed(if State.menu then "menu" else "layby")
		if not State.menu then
			Hud.teach()
		end
	end
end)

Net.event("Ready"):FireServer()
while not State.profile do
	task.wait(0.05)
end
if not State.run then
	home(true)
end
