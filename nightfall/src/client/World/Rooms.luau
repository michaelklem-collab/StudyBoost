--!strict
-- Which room you're in, and what that means for the ears and feet.

local CollectionService = game:GetService("CollectionService")

local Rooms = {}

export type Room = { model: Instance, from: Vector3, to: Vector3 }

local rooms: { [Instance]: Room } = {}

local function add(model: Instance)
	local from, to = model:GetAttribute("From") :: Vector3?, model:GetAttribute("To") :: Vector3?
	if from and to then
		rooms[model] = { model = model, from = from, to = to }
	end
end

function Rooms.at(p: Vector3): Room?
	for _, room in rooms do
		if p.X > room.from.X - 0.6 and p.X < room.to.X + 0.6 and p.Z > room.from.Z - 0.6 and p.Z < room.to.Z + 0.6 and math.abs(p.Y - room.from.Y) < 90 then
			return room
		end
	end
	return nil
end

function Rooms.step(p: Vector3): string
	local room = Rooms.at(p)
	return "step_" .. ((room and room.model:GetAttribute("Step") :: string?) or "concrete")
end

function Rooms.near(p: Vector3, reach: number): { Room }
	local list = {}
	for _, room in rooms do
		local middle = (room.from + room.to) / 2
		if (middle - p).Magnitude < reach then
			table.insert(list, room)
		end
	end
	table.sort(list, function(a: any, b: any)
		return ((a.from + a.to) / 2 - p).Magnitude < ((b.from + b.to) / 2 - p).Magnitude
	end)
	return list
end

function Rooms.start()
	for _, model in CollectionService:GetTagged("Room") do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal("Room"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Room"):Connect(function(model)
		rooms[model] = nil
	end)
end

return Rooms
