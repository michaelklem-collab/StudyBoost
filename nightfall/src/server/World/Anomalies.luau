--!strict
-- Ways for a room to be wrong. It remembers these places well, but nobody's memory is
-- perfect. Each of these can be put into any room and taken out again.

local CollectionService = game:GetService("CollectionService")

local Anomalies = {}

type Wrong = { at: Vector3, undo: () -> () }
type Kind = { id: string, make: (level: any, room: any, seed: Random) -> Wrong? }

local function furniture(level: any, room: any, kinds: { string }, seed: Random): any
	local options = {}
	for _, item in level.loose do
		if item.room == room.id and not item.wrong and table.find(kinds, item.kind) then
			table.insert(options, item)
		end
	end
	return if #options > 0 then options[seed:NextInteger(1, #options)] else nil
end

local MOVABLE = { "chair", "swivel", "plant", "trolley", "crate", "drip", "barrel", "gurney" }

local function moved(level: any, room: any, seed: Random, kinds: { string }, change: (any) -> CFrame): Wrong?
	local item = furniture(level, room, kinds, seed)
	if not item then
		return nil
	end
	item.wrong = true
	local to = change(item)
	item.model:PivotTo(to)
	return {
		at = Vector3.new(item.home.X, level.origin.Y + 3, item.home.Z),
		undo = function()
			item.wrong = nil
			item.model:PivotTo(item.home)
		end,
	}
end

-- A clear stretch of wall.
local function wall(level: any, room: any, seed: Random, width: number): (any, CFrame?)
	local options = {}
	for _, blank in level.blanks do
		if blank.room == room.id and not blank.taken and blank.width >= width then
			table.insert(options, blank)
		end
	end
	if #options == 0 then
		return nil, nil
	end
	local blank = options[seed:NextInteger(1, #options)]
	local along = blank.at - (if blank.side == "n" or blank.side == "s" then room.x else room.z)
	return blank, level:onWall(room.id, blank.side, along, 0, 0.1)
end

local function hung(level: any, room: any, seed: Random, width: number, make: (Model, CFrame) -> ()): Wrong?
	local blank, at = wall(level, room, seed, width)
	if not blank or not at then
		return nil
	end
	blank.taken = true
	local model = Instance.new("Model")
	model.Name = "Wrong"
	make(model, at)
	model.WorldPivot = at * CFrame.new(0, 6, 0)
	model.Parent = room.model
	return {
		at = (at * CFrame.new(0, 3, -1.5)).Position,
		undo = function()
			blank.taken = nil
			model:Destroy()
		end,
	}
end

Anomalies.list = {
	-- Furniture on the ceiling, as if that were usual.
	{
		id = "ceiling",
		make = function(level: any, room: any, seed: Random): Wrong?
			return moved(level, room, seed, MOVABLE, function(item: any): CFrame
				return CFrame.new(item.home.X, level.origin.Y + room.h, item.home.Z) * item.home.Rotation * CFrame.Angles(0, 0, math.pi)
			end)
		end,
	},
	{
		id = "floating",
		make = function(level: any, room: any, seed: Random): Wrong?
			return moved(level, room, seed, MOVABLE, function(item: any): CFrame
				return item.home * CFrame.new(0, 3.4, 0) * CFrame.Angles(0.35, 0.5, 0.3)
			end)
		end,
	},
	{
		id = "giant",
		make = function(level: any, room: any, seed: Random): Wrong?
			local item = furniture(level, room, { "chair", "swivel", "plant" }, seed)
			if not item then
				return nil
			end
			item.wrong = true
			item.model:ScaleTo(1.9)
			return {
				at = Vector3.new(item.home.X, level.origin.Y + 3, item.home.Z),
				undo = function()
					item.wrong = nil
					item.model:ScaleTo(1)
					item.model:PivotTo(item.home)
				end,
			}
		end,
	},
	-- A door that was never there, and goes nowhere.
	{
		id = "door",
		make = function(level: any, room: any, seed: Random): Wrong?
			return hung(level, room, seed, 9, function(model: Model, at: CFrame)
				level:part(model, Vector3.new(5, 8.2, 0.2), at * CFrame.new(0, 4.1, 0), Color3.fromRGB(40, 30, 24), Enum.Material.Wood)
				level:part(model, Vector3.new(4.3, 7.8, 0.35), at * CFrame.new(0, 3.9, -0.05), Color3.fromRGB(116, 34, 30), Enum.Material.Wood)
				for _, x in { -1.6, 1.6 } do
					-- A handle on each side.
					level:part(model, Vector3.new(0.6, 0.16, 0.4), at * CFrame.new(x, 3.5, -0.35), Color3.fromRGB(170, 146, 90), Enum.Material.Metal)
				end
			end)
		end,
	},
	-- One of the staff, face to the wall.
	{
		id = "visitor",
		make = function(level: any, room: any, seed: Random): Wrong?
			return hung(level, room, seed, 9, function(model: Model, at: CFrame)
				local Props = require(script.Parent.Props) :: any
				Props.kept(level, model, at * CFrame.new(0, 0, -1.2) * CFrame.Angles(0, math.pi, 0), {})
			end)
		end,
	},
	{
		id = "sign",
		make = function(level: any, room: any, seed: Random): Wrong?
			return hung(level, room, seed, 9, function(model: Model, at: CFrame)
				local words = { "NOITPECER", "PLEASE KEEP THIS DOOR WET", "NO SMILING", "THANK YOU FOR NOT LEAVING", "EXIT  (SORRY)", "FORTY-ONE\nFORTY-ONE\nFORTY-TWO" }
				local Props = require(script.Parent.Props) :: any
				Props.sign(level, model, at * CFrame.new(0, 6, 0), { words = words[seed:NextInteger(1, #words)], w = 6, h = 2, size = 32 })
			end)
		end,
	},
	-- Hands going round the wrong way, on far too large a face.
	{
		id = "clock",
		make = function(level: any, room: any, seed: Random): Wrong?
			return hung(level, room, seed, 9, function(model: Model, at: CFrame)
				local Props = require(script.Parent.Props) :: any
				Props.clock(level, model, at * CFrame.new(0, 6, 0), { hour = 9, minute = 43 })
				model:ScaleTo(2.4)
				CollectionService:AddTag(model, "Backwards")
			end)
		end,
	},
	{
		id = "eyes",
		make = function(level: any, room: any, seed: Random): Wrong?
			return hung(level, room, seed, 9, function(model: Model, at: CFrame)
				-- A portrait, larger than life, looking at the middle of the room.
				level:part(model, Vector3.new(4.4, 5.6, 0.2), at * CFrame.new(0, 5.6, 0), Color3.fromRGB(60, 44, 30), Enum.Material.Wood)
				level:part(model, Vector3.new(3.8, 5, 0.1), at * CFrame.new(0, 5.6, -0.12), Color3.fromRGB(34, 30, 28), Enum.Material.Fabric)
				level:part(model, Vector3.new(1.5, 2.6, 0.1), at * CFrame.new(0, 5.8, -0.18), Color3.fromRGB(150, 140, 124), Enum.Material.SmoothPlastic)
				for _, x in { -0.34, 0.34 } do
					level:part(model, Vector3.new(0.3, 0.5, 0.06), at * CFrame.new(x, 6.2, -0.25), Color3.fromRGB(8, 8, 8), Enum.Material.SmoothPlastic)
				end
			end)
		end,
	},
	{
		id = "shoes",
		make = function(level: any, room: any, _seed: Random): Wrong?
			-- One pair, in the middle of the floor, toes towards the door you came in by.
			local model = Instance.new("Model")
			model.Name = "Wrong"
			local Props = require(script.Parent.Props) :: any
			local at = CFrame.new(room.center)
			for i = 0, 2 do
				Props.shoes(level, model, at * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(-1, 0, -1.6), { n = 3 })
			end
			model.Parent = room.model
			return {
				at = room.center + Vector3.new(0, 2, 0),
				undo = function()
					model:Destroy()
				end,
			}
		end,
	},
	{
		id = "red",
		make = function(level: any, room: any, seed: Random): Wrong?
			local lamps = {}
			for _, lamp in level.lamps do
				if lamp.room == room.id and not lamp.red then
					table.insert(lamps, lamp)
				end
			end
			if #lamps == 0 then
				return nil
			end
			local lamp: any = lamps[seed:NextInteger(1, #lamps)]
			lamp.red = true
			lamp.model:SetAttribute("Red", true)
			return {
				at = Vector3.new(lamp.at.X, level.origin.Y + 3, lamp.at.Z),
				undo = function()
					lamp.red = nil
					lamp.model:SetAttribute("Red", nil)
				end,
			}
		end,
	},
} :: { Kind }

-- Makes one thing wrong in a room, of a kind not in `skip`. Returns what it did.
function Anomalies.make(level: any, room: any, seed: Random, skip: { [string]: boolean }): (string?, Wrong?)
	local order = {}
	for _, kind in Anomalies.list do
		if not skip[kind.id] then
			table.insert(order, seed:NextInteger(1, #order + 1), kind)
		end
	end
	for _, kind in order do
		local wrong = kind.make(level, room, seed)
		if wrong then
			return kind.id, wrong
		end
	end
	return nil, nil
end

return Anomalies
