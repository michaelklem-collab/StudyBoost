--!strict
-- The land below. Writes the terrain and builds the landmarks once, when a server starts.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Landmarks = require(Shared.Lib.Landmarks)
local Voxels = require(Shared.Lib.Voxels)

local Wilds = {}

function Wilds.start()
	Voxels.dress(Workspace.Terrain)
	task.spawn(function()
		-- Set this attribute on Workspace for a quicker start while testing in Studio.
		if not Workspace:GetAttribute("SkipLand") then
			Voxels.wilds()
		end
		Landmarks.build()
		Workspace:SetAttribute("WildsReady", true)
	end)
end

return Wilds
