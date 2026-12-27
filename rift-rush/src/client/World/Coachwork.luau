--!strict
-- Turns a vehicle's shapes into parts: smooth meshes when this device can make them,
-- plain blocks when it can't. Used on the road, in the garage and on shop cards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bodies = require(Shared.Lib.Bodies)
local Shop = require(Shared.Config.Shop)
local Vehicles = require(Shared.Config.Vehicles)
local Meshes = require(script.Parent.Meshes)

local Coachwork = {}

export type Piece = { part: BasePart, at: CFrame }
export type Shell = { body: { Piece }, wheels: { { Piece } }, blades: { { piece: Piece, at: Vector3 } }, look: string, shape: Bodies.Body, folder: Folder }

local function tintOf(layer: Bodies.Layer, paint: { Color3 }): Color3
	return if layer.tint == "first" then paint[1] elseif layer.tint == "second" then paint[2] else Color3.new(1, 1, 1)
end

local function dress(part: BasePart, layer: Bodies.Layer, color: Color3, parent: Instance)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = layer.material
	part.Transparency = layer.clear
	part.Reflectance = layer.shine
	part.CastShadow = layer.clear == 0
	part.Color = color
	part.Parent = parent
end

-- Yields the first time a look is needed, while its meshes are made.
local function pieces(name: string, layers: { Bodies.Layer }, paint: { Color3 }, parent: Instance): { Piece }
	local list: { Piece } = {}
	for i, layer in layers do
		local tint = tintOf(layer, paint)
		local template = Meshes.get(`{name}{i}`, function()
			return layer.mesh
		end, false)
		if template then
			local part = Meshes.place(template, CFrame.identity, 1)
			dress(part, layer, tint, parent)
			table.insert(list, { part = part, at = CFrame.new(template.middle) })
		else
			for _, block in layer.blocks do
				-- Slivers don't read as anything without the smooth shape around them.
				if math.max(block.size.X, block.size.Y, block.size.Z) > 0.7 then
					local part = Instance.new("Part")
					part.TopSurface = Enum.SurfaceType.Smooth
					part.BottomSurface = Enum.SurfaceType.Smooth
					if block.round == "cylinder" then
						part.Shape = Enum.PartType.Cylinder
					elseif block.round == "ball" then
						local mesh = Instance.new("SpecialMesh")
						mesh.MeshType = Enum.MeshType.Sphere
						mesh.Parent = part
					end
					part.Size = block.size
					dress(part, layer, if layer.tint == "own" then block.color else tint, parent)
					table.insert(list, { part = part, at = block.cf })
				end
			end
		end
	end
	return list
end

function Coachwork.paint(id: string): { Color3 }
	local paint = Shop.byId[id]
	return if paint and paint.kind == "paint" then paint.colors else Shop.byId.sunset.colors
end

function Coachwork.build(id: string, skin: string, paint: string): Shell
	local look = Bodies.look(id, skin)
	local shape = Bodies.build(look)
	local folder = Instance.new("Folder")
	folder.Name = look
	local colors = Coachwork.paint(paint)
	local shell: Shell = { body = pieces(`{look}_body`, shape.layers, colors, folder), wheels = {}, blades = {}, look = look, shape = shape, folder = folder }
	local car = Vehicles.byId[id]
	if car.wheel > 0 then
		-- Skins bring their own wheels; the buggy keeps its big ones' place.
		for i in car.wheels do
			shell.wheels[i] = pieces(`{look}_wheel`, shape.wheel, colors, folder)
		end
	end
	for _, prop in shape.props do
		for i = 0, 1 do
			local blade = Instance.new("Part")
			blade.Size = Vector3.new(prop.radius * 2, 0.34, 0.1)
			blade.TopSurface = Enum.SurfaceType.Smooth
			blade.BottomSurface = Enum.SurfaceType.Smooth
			dress(blade, { mesh = nil :: any, material = Enum.Material.Wood, tint = "own", clear = 0, shine = 0, blocks = {} }, Color3.fromRGB(92, 66, 44), folder)
			table.insert(shell.blades, { piece = { part = blade, at = CFrame.new(prop.at) * CFrame.Angles(0, 0, i * math.pi / 2) }, at = prop.at })
		end
	end
	return shell
end

-- Where every part goes. `turn` is how far the wheels have rolled, `steer` how far the
-- front ones are turned, and `drops` how far each wheel hangs below its usual place.
function Coachwork.pose(shell: Shell, id: string, frame: CFrame, body: CFrame, turn: number, steer: number, drops: { number }?, parts: { BasePart }, frames: { CFrame })
	for _, piece in shell.body do
		table.insert(parts, piece.part)
		table.insert(frames, body * piece.at)
	end
	local car = Vehicles.byId[id]
	for i, wheel in shell.wheels do
		local hub = frame * CFrame.new(car.wheels[i] - Vector3.new(0, if drops then drops[i] else 0, 0))
		if car.wheels[i].Z < 0 then
			hub *= CFrame.Angles(0, -steer * 0.5, 0)
		end
		hub *= CFrame.Angles(-turn, 0, 0)
		for _, piece in wheel do
			table.insert(parts, piece.part)
			table.insert(frames, hub * piece.at)
		end
	end
	for i, blade in shell.blades do
		table.insert(parts, blade.piece.part)
		table.insert(frames, body * CFrame.new(blade.at) * CFrame.Angles(0, 0, turn * 1.7 + (i % 2) * math.pi / 2))
	end
end

return Coachwork
