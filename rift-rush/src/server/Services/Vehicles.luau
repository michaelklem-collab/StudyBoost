--!strict
-- One vehicle per player. The server makes it, seats people in it and puts it away; the
-- driver's own device moves it (it has network ownership while they are driving), and the
-- races check for themselves that what they see is possible.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Vehicles)
local Game = require(Shared.Config.Game)
local Wilds = require(Shared.Config.Wilds)
local Bodies = require(Shared.Lib.Bodies)
local Data = require(script.Parent.Data)
local Characters = require(script.Parent.Characters)

local Vehicles = {}

export type Car = { owner: Player, info: Config.Vehicle, model: Model, chassis: Part, seat: VehicleSeat, guest: Seat, emptySince: number }

local cars: { [Player]: Car } = {}
local folder: Folder
local GROUP, PEOPLE = "Vehicles", "People"
local LEFT_FOR = 150 -- seconds an empty vehicle waits for its owner

function Vehicles.of(player: Player): Car?
	return cars[player]
end

local function occupant(seat: VehicleSeat | Seat): Player?
	local humanoid = seat.Occupant
	return if humanoid and humanoid.Parent then Players:GetPlayerFromCharacter(humanoid.Parent :: Model) else nil
end
Vehicles.occupant = occupant

-- The car this player is at the wheel of.
function Vehicles.driving(player: Player): Car?
	local car = cars[player]
	return if car and occupant(car.seat) == player then car else nil
end

function Vehicles.unseat(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		-- Break the weld now rather than next frame, so moving the player leaves the car behind.
		local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		humanoid.Sit = false
	end
end

function Vehicles.putAway(player: Player)
	local car = cars[player]
	if car then
		cars[player] = nil
		for _, seat in { car.seat, car.guest } :: { VehicleSeat | Seat } do
			local who = occupant(seat)
			if who then
				Vehicles.unseat(who)
			end
		end
		car.model:Destroy()
	end
end

local function block(name: string, class: string, size: Vector3, cf: CFrame, parent: Instance): any
	local part = Instance.new(class :: any) :: any
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Transparency = 1
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CollisionGroup = GROUP
	part.Parent = parent
	return part
end

local function build(player: Player, info: Config.Vehicle, skin: string, paint: string, at: CFrame): Car
	local model = Instance.new("Model")
	model.Name = `{player.Name}'s {info.name}`
	-- Slippery, so it slides along what it bumps into instead of climbing it.
	local chassis: Part = block("Chassis", "Part", info.size, at, model)
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0, 0, 100, 1)
	chassis.Anchored = true
	local function fix(part: BasePart)
		part.CanCollide = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = part
		weld.Parent = part
	end
	local seat: VehicleSeat = block("Wheel", "VehicleSeat", Vector3.new(2, 0.4, 2), at * CFrame.new(info.seat), model)
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	fix(seat)
	local guest: Seat = block("Guest", "Seat", Vector3.new(2, 0.4, 2), at * CFrame.new(info.guest), model)
	fix(guest)
	model.PrimaryPart = chassis
	model:SetAttribute("Kind", info.id)
	model:SetAttribute("Skin", skin)
	model:SetAttribute("Paint", paint)
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("OwnerName", player.DisplayName)
	model.Parent = folder
	return { owner = player, info = info, model = model, chassis = chassis, seat = seat, guest = guest, emptySince = os.clock() }
end

local looking = RaycastParams.new()
looking.IgnoreWater = true
looking.RespectCanCollide = true

-- What is below: the top of the ground, or of the water over it.
function Vehicles.floor(at: Vector3): Vector3
	looking.CollisionGroup = GROUP
	local hit = Workspace:Raycast(at + Vector3.new(0, 5, 0), Vector3.new(0, -700, 0), looking)
	local y = if hit then hit.Position.Y else Wilds.SEA
	return Vector3.new(at.X, math.max(y, Wilds.SEA), at.Z)
end

-- Can the driver carry on moving it? Only while somebody is at the wheel.
local function release(car: Car)
	car.chassis.Anchored = false
	pcall(function()
		car.chassis:SetNetworkOwner(car.owner)
	end)
end

-- Left standing: level, on the ground, and fixed there. A Skyskiff waits in the air.
local function park(car: Car)
	local at = car.chassis.Position
	local floor = Vehicles.floor(at)
	local look = car.chassis.CFrame.LookVector * Vector3.new(1, 0, 1)
	local y = if car.info.mode == "air" then math.max(at.Y, floor.Y + car.info.ride) else floor.Y + car.info.ride
	local where = Vector3.new(at.X, y, at.Z)
	car.chassis.Anchored = true
	car.chassis.AssemblyLinearVelocity = Vector3.zero
	car.chassis.AssemblyAngularVelocity = Vector3.zero
	car.model:PivotTo(if look.Magnitude > 0.1 then CFrame.lookAt(where, where + look) else CFrame.new(where))
	car.emptySince = os.clock()
end

function Vehicles.sit(player: Player, seat: VehicleSeat | Seat): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or seat.Occupant then
		return false
	end
	Vehicles.unseat(player)
	local chair = seat :: Seat
	chair:Sit(humanoid)
	return true
end

function Vehicles.canDriveAt(player: Player): string?
	local root = Characters.root(player)
	if not root or player:GetAttribute("Rift") ~= nil then
		return "Vehicles are for the Wilds"
	elseif player:GetAttribute("Trading") then
		return "Finish your trade first"
	elseif root.Position.Y > Config.SUMMON_BELOW or root.Position.X > Game.RiftOriginX - 1500 then
		return "Go down to the Wilds first. There's no parking up here"
	end
	return nil
end

-- Brings the player's chosen vehicle to them and puts them at the wheel.
function Vehicles.summon(player: Player, id: string): string?
	local profile = Data.get(player)
	local root = Characters.root(player)
	if not profile or not root then
		return "Not ready yet"
	end
	local info = Config.byId[if id == "" then profile.equipped.vehicle else id]
	if not info or not profile.owned.vehicle[info.id] then
		return "You don't have that one yet"
	end
	local problem = Vehicles.canDriveAt(player)
	if problem then
		return problem
	end
	Vehicles.putAway(player)
	Vehicles.unseat(player)
	profile.equipped.vehicle = info.id
	Data.push(player, "equipped")
	-- Facing the way they face, in the first direction with room for it.
	looking.CollisionGroup = GROUP
	local here = root.Position
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else -Vector3.zAxis
	local place = here
	for _, turn in { 0, 90, -90, 180 } do
		local way = CFrame.Angles(0, math.rad(turn), 0) * look
		if not Workspace:Raycast(here + Vector3.new(0, 1, 0), way * 17, looking) then
			place = here + way * 9
			break
		end
	end
	local floor = Vehicles.floor(place)
	if floor.Y < here.Y - 40 and info.mode ~= "air" then
		floor = Vector3.new(place.X, here.Y - 2, place.Z) -- on a high ledge: start at their height
	end
	local at = floor + Vector3.new(0, info.ride + 0.4, 0)
	local car = build(player, info, Bodies.look(info.id, profile.equipped.skin), profile.equipped.paint, CFrame.lookAt(at, at + look))
	cars[player] = car
	car.seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if cars[player] ~= car then
			return
		end
		local who = occupant(car.seat)
		if who == player then
			release(car)
		elseif who then
			Vehicles.unseat(who) -- only the owner drives
		else
			park(car)
		end
	end)
	if Vehicles.sit(player, car.seat) then
		release(car)
	end
	return nil
end

-- New paint or bodywork goes on a vehicle that's already out.
function Vehicles.dress(player: Player)
	local car, profile = cars[player], Data.get(player)
	if car and profile then
		car.model:SetAttribute("Skin", Bodies.look(car.info.id, profile.equipped.skin))
		car.model:SetAttribute("Paint", profile.equipped.paint)
	end
end

-- Back to the wheel of the car that's standing there.
function Vehicles.board(player: Player, ownerId: number): string?
	local owner = Players:GetPlayerByUserId(ownerId)
	local car = if owner then cars[owner] else nil
	local root = Characters.root(player)
	if not car or not root or player:GetAttribute("Rift") ~= nil then
		return "It has gone"
	elseif (root.Position - car.chassis.Position).Magnitude > 30 then
		return "Too far away"
	end
	return if Vehicles.sit(player, if owner == player then car.seat else car.guest) then nil else "That seat is taken"
end

function Vehicles.leave(player: Player): string?
	Vehicles.unseat(player)
	return nil
end

function Vehicles.honk(player: Player): boolean
	local car = Vehicles.driving(player)
	if car then
		car.model:SetAttribute("Honk", ((car.model:GetAttribute("Honk") :: number?) or 0) + 1)
	end
	return car ~= nil
end

-- Moves a car and everybody in it, and holds it still until `drop` says go.
function Vehicles.hold(car: Car, at: CFrame)
	car.chassis.Anchored = true
	car.chassis.AssemblyLinearVelocity = Vector3.zero
	car.chassis.AssemblyAngularVelocity = Vector3.zero
	car.model:PivotTo(at)
end
Vehicles.drop = release

local function group(character: Model)
	local function set(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = PEOPLE
		end
	end
	for _, item in character:GetDescendants() do
		set(item)
	end
	character.DescendantAdded:Connect(set)
end

function Vehicles.start()
	folder = Instance.new("Folder")
	folder.Name = "Vehicles"
	folder.Parent = Workspace
	-- Nobody can be run over, and nobody can ram anybody: vehicles pass through people and
	-- each other, and only meet the world.
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:RegisterCollisionGroup(PEOPLE)
	PhysicsService:CollisionGroupSetCollidable(GROUP, PEOPLE, false)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	local function watch(player: Player)
		player.CharacterAdded:Connect(group)
		if player.Character then
			group(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(Vehicles.putAway)
	Characters.beforeMoving = function(player: Player)
		Vehicles.unseat(player)
		Vehicles.putAway(player)
	end

	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.clock()
			for player, car in table.clone(cars) do
				local at = car.chassis.Position
				if occupant(car.seat) then
					car.emptySince = now
				end
				if now - car.emptySince > LEFT_FOR or at.Y < Wilds.SEA - 80 or math.abs(at.X) > Wilds.OCEAN or math.abs(at.Z) > Wilds.OCEAN then
					Vehicles.putAway(player)
				end
			end
		end
	end)
end

return Vehicles
