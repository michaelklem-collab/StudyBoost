--!strict
-- Doors swing here; whether you can walk through one is the server's business.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Doors = {}

type Leaf = { parts: { BasePart }, offsets: { CFrame }, hinge: CFrame, swing: number, rise: number }
type Door = { model: Instance, leaves: { Leaf }, at: number, to: number }

local doors: { [Instance]: Door } = {}
local moving: { [Door]: boolean } = {}

local function pose(door: Door)
	-- Eases out, with the last inch slow, the way old closers do.
	local k = 1 - (1 - door.at) ^ 2.2
	for _, leaf in door.leaves do
		local at = leaf.hinge * CFrame.new(0, leaf.rise * k, 0) * CFrame.Angles(0, leaf.swing * k * 1.68, 0)
		for i, part in leaf.parts do
			part.CFrame = at * leaf.offsets[i]
		end
	end
end

local function add(model: Instance)
	task.spawn(function()
		-- Everything inside arrives with it, but not always in the same frame.
		task.wait()
		local door: Door = { model = model, leaves = {}, at = 0, to = 0 }
		for _, item in model:GetChildren() do
			if item.Name == "Leaf" then
				local hinge: CFrame = item:GetAttribute("Hinge") :: any
				local leaf: Leaf = {
					parts = {},
					offsets = {},
					hinge = hinge,
					swing = (item:GetAttribute("Swing") :: number?) or 0,
					rise = (item:GetAttribute("Rise") :: number?) or 0,
				}
				for _, part: any in item:GetChildren() do
					if part:IsA("BasePart") then
						table.insert(leaf.parts, part)
						table.insert(leaf.offsets, hinge:ToObjectSpace(part.CFrame) :: CFrame)
					end
				end
				table.insert(door.leaves, leaf)
			end
		end
		doors[model] = door
		local function read(now: boolean?)
			door.to = if model:GetAttribute("Open") then 1 else 0
			if now then
				door.at = door.to
				pose(door)
			else
				moving[door] = true
			end
		end
		model:GetAttributeChangedSignal("Open"):Connect(function()
			read()
		end)
		read(true)
	end)
end

function Doors.start()
	for _, model in CollectionService:GetTagged("Door") do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal("Door"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Door"):Connect(function(model)
		local door = doors[model]
		if door then
			moving[door] = nil
			doors[model] = nil
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		for door in moving do
			local speed = if door.model:GetAttribute("Kind") == "shutter" then 0.8 elseif door.to == 1 then 1.7 else 2.6
			local left = door.to - door.at
			door.at += math.clamp(left, -dt * speed, dt * speed)
			pose(door)
			if door.at == door.to then
				moving[door] = nil
			end
		end
	end)
end

return Doors
