--!strict
-- Client start-up and the frame loop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Islands = require(Shared.Config.Islands)
local Formulas = require(Shared.Lib.Formulas)

local Client = script.Parent
local State = require(Client.State)
local Audio = require(Client.Audio)
local World = Client.World
local Actors = require(World.Actors)
local Ambience = require(World.Ambience)
local Critters = require(World.Critters)
local Decor = require(World.Decor)
local Driving = require(World.Driving)
local EventFx = require(World.EventFx)
local Flora = require(World.Flora)
local Folk = require(World.Folk)
local Fx = require(World.Fx)
local Garnish = require(World.Garnish)
local Glider = require(World.Glider)
local Loot = require(World.Loot)
local Movement = require(World.Movement)
local Nametags = require(World.Nametags)
local Skyline = require(World.Skyline)
local Town = require(World.Town)
local Wander = require(World.Wander)
local Ui = Client.Ui
local Atlas = require(Ui.Atlas)
local BuildMode = require(Ui.BuildMode)
local CreaturePanel = require(Ui.CreaturePanel)
local HomePanels = require(Ui.HomePanels)
local Hud = require(Ui.Hud)
local Journal = require(Ui.Journal)
local Panels = require(Ui.Panels)
local Popups = require(Ui.Popups)
local RiftPanel = require(Ui.RiftPanel)
local Roam = require(Ui.Roam)
local Screen = require(Ui.Screen)
local Talk = require(Ui.Talk)
local Title = require(Ui.Title)
local TradePanel = require(Ui.TradePanel)
local Tutorial = require(Client.Tutorial)

local player = Players.LocalPlayer

-- Boop -----------------------------------------------------------------------------

local lastBoop = 0

local function boop()
	local now = os.clock()
	local root = Movement.root()
	if not root or now - lastBoop < Game.BoopCooldown then
		return
	end
	lastBoop = now
	if Driving.dash then
		Net.event("Boop"):FireServer() -- behind the wheel, it honks
		return
	end
	Decor.glove(player) -- immediately, without waiting for the server
	if State.rift then
		Net.event("Boop"):FireServer()
	else
		if not Wander.boop(root.Position) and not Folk.boop(root.Position, Game.BoopRadius) then
			Audio.play("boop", 1.6)
		end
		Tutorial.booped()
	end
end

UserInputService.InputBegan:Connect(function(input, handled)
	if handled then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX or input.UserInputType == Enum.UserInputType.MouseButton1 then
		boop()
	end
end)

-- Things you walk into at home ---------------------------------------------------------

local insidePortal = false
local jarAt = 0

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function stepHome()
	local root = Movement.root()
	local profile = State.profile
	if State.rift or not root or not profile then
		return
	end
	local island = Folk.islandAt(root.Position)
	local center = if island then island:GetAttribute("Center") :: CFrame? else nil
	if not center then
		insidePortal = false
		return
	end
	local spots = Islands.spots
	local near = flatDistance(root.Position, (center * CFrame.new(spots.portal)).Position) < 5.5
	if near and not insidePortal and not Hud.building then
		if profile.tutorial == 0 then
			if Tutorial.portalOpen then
				task.spawn(State.ask, "StartRift", "jungle", 1)
			end
		elseif not Panels.open then
			Panels.show("Rifts")
		end
	end
	insidePortal = near and (profile.tutorial > 0 or Tutorial.portalOpen)

	if island == Folk.myIsland() and profile.tutorial > 0 then
		local now = os.clock()
		if now > jarAt and flatDistance(root.Position, (center * CFrame.new(spots.jar)).Position) < 6 then
			jarAt = now + 4
			if Formulas.jar(profile, math.floor(Workspace:GetServerTimeNow())) >= 1 then
				task.spawn(function()
					local ok, coins = State.ask("CollectJar")
					if ok then
						Fx.say((center * CFrame.new(spots.jar)).Position + Vector3.new(0, 6, 0), `+{coins} coins`, Color3.fromRGB(255, 214, 90), 34)
						Audio.play("gem")
					end
				end)
			end
		end
		if not profile.daily.bonus and now > jarAt and flatDistance(root.Position, (center * CFrame.new(spots.gift)).Position) < 6 then
			jarAt = now + 4
			task.spawn(function()
				if State.ask("ClaimDaily") then
					Fx.say((center * CFrame.new(spots.gift)).Position + Vector3.new(0, 6, 0), "Daily gift!", Color3.fromRGB(200, 160, 255), 34)
					Audio.play("win")
				end
			end)
		end
	end
end

-- Rifts --------------------------------------------------------------------------------

Net.event("RiftJoined").OnClientEvent:Connect(function(data: any)
	Panels.close()
	BuildMode.stop()
	State.rift = data
	EventFx.setGravity(data.gravity)
	State.riftChanged:fire(data)
	Critters.joined(data)
	Loot.joined(data)
	Tutorial.target = if data.tutorial and data.critters[1] then data.critters[1].pos + Vector3.new(0, 7, 0) else nil
	if data.event then
		EventFx.begin(data.event.id, data.event.endsAt, data.event.payload)
	end
end)

Net.event("RiftLeft").OnClientEvent:Connect(function()
	EventFx.stop()
	State.rift = nil
	EventFx.setGravity(1)
	Movement.cancel()
	Critters.clear()
	Loot.clear()
	State.riftChanged:fire(nil)
end)

-- Start ----------------------------------------------------------------------------------

Fx.start()
Actors.start()
Screen.start()
Title.start()
Panels.start()
BuildMode.init()
RiftPanel.start()
CreaturePanel.start()
HomePanels.start()
Journal.start()
TradePanel.start()
Talk.start()
Popups.start()
Hud.start(boop)
Hud.drive = Roam.drive
Roam.start()
Atlas.start()
Movement.start()
Critters.start()
Loot.start()
Folk.start()
Decor.start()
EventFx.start()
Garnish.start()
Flora.start()
Skyline.start()
Town.start()
Driving.start()
Glider.start()
Wander.start()
Ambience.start()
Nametags.start()
Tutorial.start()
Audio.start()
State.start()

-- The backpack and health bar have no use here.
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

RunService.PreSimulation:Connect(function(dt: number)
	Movement.step(dt)
	Driving.control(dt)
end)

RunService:BindToRenderStep("RiftRush", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	Driving.step(dt)
	Glider.step(dt)
	Folk.step(dt)
	Critters.step(dt)
	Actors.step(dt)
	Loot.step(dt)
	Decor.step(dt)
	EventFx.step(dt)
	Fx.step(dt)
	Garnish.step()
	Flora.step()
	Skyline.step()
	Town.step()
	Wander.step()
	Ambience.step()
	BuildMode.step()
	stepHome()
	Tutorial.step()
	Roam.step()
	Hud.step()
	local here = Movement.root()
	Talk.step(if here then here.Position else nil)
	TradePanel.step()
end)

-- Everything is listening now, so the server can send our profile.
Net.event("Ready"):FireServer()
