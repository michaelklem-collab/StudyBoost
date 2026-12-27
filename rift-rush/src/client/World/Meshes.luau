--!strict
-- Turns the numbers from Lib/Forge into MeshParts on this device.
--
-- Roblox only allows this in a published game when "Allow Mesh / Image APIs" is switched
-- on in the game's Security settings. When it's off (or a phone runs out of room for
-- meshes) `Meshes.get` returns nil and callers fall back to plain parts, so the game
-- always works and only the looks change.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Forge = require(ReplicatedStorage:WaitForChild("Shared").Lib.Forge)

local Meshes = {}

export type Template = { part: MeshPart, middle: Vector3, size: Vector3 }

Meshes.allowed = nil :: boolean?

local ready: { [string]: Template } = {}
local failed: { [string]: boolean } = {}
local STEPS = 900 -- how many points or faces to add before letting a frame through

local function fill(editable: EditableMesh, mesh: Forge.Mesh, middle: Vector3)
	local points, normals, colors = {}, {}, {}
	for i, p in mesh.points do
		points[i] = editable:AddVertex(p - middle)
		normals[i] = editable:AddNormal(mesh.normals[i])
		colors[i] = editable:AddColor(mesh.colors[i], 1)
		if i % STEPS == 0 then
			task.wait()
		end
	end
	for i, f in mesh.faces do
		local face = editable:AddTriangle(points[f[1]], points[f[2]], points[f[3]])
		editable:SetFaceNormals(face, { normals[f[1]], normals[f[2]], normals[f[3]] })
		editable:SetFaceColors(face, { colors[f[1]], colors[f[2]], colors[f[3]] })
		if i % STEPS == 0 then
			task.wait()
		end
	end
end

local function make(mesh: Forge.Mesh, twoSided: boolean): Template
	local editable = AssetService:CreateEditableMesh()
	assert(editable, "no room for another mesh")
	-- Centred on its own box, so a part's CFrame and the mesh agree about the middle.
	local middle, size = Forge.bounds(mesh)
	fill(editable, mesh, middle)
	local content = Content.fromObject(editable)
	-- Finished meshes can be packed away to give their memory back. Fine if we can't.
	local packed = false
	pcall(function()
		local result, opaque = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = opaque
			packed = true
		end
	end)
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	if packed then
		pcall(editable.Destroy, editable)
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.DoubleSided = twoSided
	part.Size = size
	return { part = part, middle = middle, size = size }
end

-- Yields the first time each name is asked for.
function Meshes.get(name: string, build: () -> Forge.Mesh, twoSided: boolean): Template?
	if ready[name] then
		return ready[name]
	elseif failed[name] or Meshes.allowed == false then
		return nil
	end
	local ok, result = pcall(function()
		return make(build(), twoSided)
	end)
	if ok then
		Meshes.allowed = true
		ready[name] = result
		return result
	end
	failed[name] = true
	if Meshes.allowed == nil then
		-- The very first one failed: the switch is off, so stop asking.
		Meshes.allowed = false
		warn(`[Meshes] Using simple shapes. To get the detailed trees and cars, turn on "Allow Mesh / Image APIs" under Security in the game's settings. ({result})`)
	end
	return nil
end

-- A copy standing on `cf`, at this scale.
function Meshes.place(template: Template, cf: CFrame, scale: number): MeshPart
	local part = template.part:Clone()
	part.Size = template.size * scale
	part.CFrame = cf * CFrame.new(template.middle * scale)
	return part
end

return Meshes
