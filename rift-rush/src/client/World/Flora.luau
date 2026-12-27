--!strict
-- Plants everything that grows. Trees near you are full meshes with thousands of leaves;
-- further away they swap to a light version, and past the haze there are none.
--
-- Two sources: Lib/Grove lists the Wilds square by square, and the server leaves "Flora"
-- markers on the islands and in rifts. Nothing here is sent over the network.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Wilds)
local Forge = require(Shared.Lib.Forge)
local Grove = require(Shared.Lib.Grove)
local Land = require(Shared.Lib.Land)
local Plants = require(Shared.Lib.Plants)
local Scenery = require(Shared.Lib.Scenery)
local State = require(script.Parent.Parent.State)
local Meshes = require(script.Parent.Meshes)

local Flora = {}

local CELL = Grove.CELL
local BUDGET = 0.0025 -- seconds a frame

-- How far things grow, in studs: rich detail, then trees, then nothing.
local HIGH = { near = 130, far = 560, small = 170, marks = 420 }
local LOW = { near = 0, far = 300, small = 60, marks = 260 }

type Layered = { template: Meshes.Template, material: Enum.Material, colors: { Color3 } }
type Cell = { x: number, z: number, plants: { Grove.Plant }, folder: Folder?, detail: number }
type Mark = { part: BasePart, detail: number, made: { Instance }, kind: string, scale: number, reach: number }

local folder: Folder
local cells: { [string]: Cell } = {}
local marks: { [BasePart]: Mark } = {}
local kits: { [string]: { Layered } | false } = {}
local queue: { () -> () } = {}
local head = 1
local nextLook = 0
local eye = Vector3.zero

local function low(): boolean
	return State.profile ~= nil and (State.profile :: any).settings.lowfx
end

-- The light version is a single mesh with its colours painted in.
local function merge(layers: { Plants.Layer }): Forge.Mesh
	local all = Forge.new()
	for _, layer in layers do
		local base = #all.points
		for i, p in layer.mesh.points do
			local tint, c = layer.colors[1], layer.mesh.colors[i]
			table.insert(all.points, p)
			table.insert(all.normals, layer.mesh.normals[i])
			table.insert(all.colors, Color3.new(c.R * tint.R, c.G * tint.G, c.B * tint.B))
		end
		for _, f in layer.mesh.faces do
			table.insert(all.faces, { f[1] + base, f[2] + base, f[3] + base })
		end
	end
	return all
end

local TONES = { Color3.new(1, 1, 1), Color3.new(0.9, 0.94, 0.86), Color3.new(1, 0.96, 0.84), Color3.new(0.86, 0.9, 0.9) }

-- The meshes for one kind. Yields the first time; nil means use plain parts.
local function kit(kind: string, far: boolean): { Layered }?
	local name = kind .. (if far then "~" else "")
	local known = kits[name]
	if known ~= nil then
		return if known then known else nil
	end
	local layers = Plants.build(kind, far)
	local made: { Layered } = {}
	if far then
		local template = Meshes.get(name, function()
			return merge(layers)
		end, true)
		if template then
			made[1] = { template = template, material = Enum.Material.LeafyGrass, colors = TONES }
		end
	else
		for i, layer in layers do
			local template = Meshes.get(`{name}{i}`, function()
				return layer.mesh
			end, layer.twoSided)
			if not template then
				break
			end
			made[i] = { template = template, material = layer.material, colors = layer.colors }
		end
		if #made < #layers then
			made = {}
		end
	end
	kits[name] = if #made > 0 then made else false
	return if #made > 0 then made else nil
end

-- Puts one plant into the world. Returns what it made.
local function grow(parent: Instance, kind: string, cf: CFrame, scale: number, tone: number, detail: number): { Instance }
	local far = detail < 2 and Plants.hasFar[kind] == true
	local layers = kit(kind, far)
	local made: { Instance } = {}
	if layers then
		for i, layer in layers do
			local part = Meshes.place(layer.template, cf, scale)
			part.Material = layer.material
			part.Color = layer.colors[(tone + i) % #layer.colors + 1]
			part.CastShadow = detail >= 2 or Plants.solid[kind] ~= nil
			part.Name = kind
			part.Parent = parent
			table.insert(made, part)
		end
	else
		local sketch = Scenery.sketch[kind]
		if sketch then
			local model = Instance.new("Model")
			model.Name = kind
			sketch(model, cf, scale)
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
			model.Parent = parent
			table.insert(made, model)
		end
	end
	return made
end

local function trunk(parent: Instance, cf: CFrame, kind: string, scale: number)
	local solid = Plants.solid[kind]
	if solid then
		local p = Instance.new("Part")
		p.Name = "Trunk"
		p.Anchored = true
		p.Transparency = 1
		p.CanTouch = false
		p.CastShadow = false
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(solid[2] * scale, solid[1] * 2 * scale, solid[1] * 2 * scale)
		p.CFrame = cf * CFrame.new(0, solid[2] * scale / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		p.Parent = parent
	end
end

local function later(job: () -> ())
	table.insert(queue, job)
end

local function distance(cell: Cell): number
	return math.sqrt((cell.x + CELL / 2 - eye.X) ^ 2 + (cell.z + CELL / 2 - eye.Z) ^ 2)
end

-- Grows (or regrows at another level of detail) one square of the Wilds.
local function plantCell(cell: Cell, detail: number, small: boolean)
	local want = detail * 2 + (if small then 1 else 0)
	if cell.detail == want then
		return
	end
	cell.detail = want
	local old = cell.folder
	local fresh = Instance.new("Folder")
	fresh.Name = "Cell"
	cell.folder = fresh
	fresh.Parent = folder
	local plain = Meshes.allowed == false
	for i, plant in cell.plants do
		local big = Plants.hasFar[plant.kind] == true or plant.kind == "cactus" or plant.scale > 0.75 and string.sub(plant.kind, 1, 4) == "rock"
		-- Plain parts cost far more each than a mesh does, so plant fewer of them.
		if (big or small) and not (plain and i % 3 ~= 0) then
			later(function()
				if cell.folder == fresh then
					local cf = CFrame.new(plant.x, plant.y, plant.z) * CFrame.Angles(0, plant.yaw, 0)
					grow(fresh, plant.kind, cf, plant.scale, plant.tone, detail)
					if small and plant.scale > 0.4 then
						trunk(fresh, cf, plant.kind, plant.scale)
					end
				end
			end)
		end
	end
	if old then
		-- The old version stays up until the new one is in.
		later(function()
			old:Destroy()
		end)
	end
end

local function dropCell(name: string, cell: Cell)
	if cell.folder then
		cell.folder:Destroy()
		cell.folder = nil
	end
	cells[name] = nil
end

local function growMark(mark: Mark, detail: number)
	if mark.detail == detail then
		return
	end
	mark.detail = detail
	local old = mark.made
	mark.made = {}
	if detail > 0 then
		later(function()
			if mark.detail ~= detail or not mark.part.Parent then
				return
			end
			-- Markers are cylinders on their side: the root is half their height below.
			local foot = mark.part.CFrame * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, -mark.part.Size.X / 2, 0)
			local tone = math.floor(math.abs(foot.X * 3 + foot.Z * 5))
			mark.made = grow(folder, mark.kind, foot * CFrame.Angles(0, tone % 7, 0), mark.scale, tone, detail)
		end)
	end
	later(function()
		for _, item in old do
			item:Destroy()
		end
	end)
end

local function look()
	local reach = if low() then LOW else HIGH
	if Meshes.allowed == false then
		reach = { near = 0, far = math.min(reach.far, 280), small = math.min(reach.small, 80), marks = reach.marks }
	end
	-- Squares near enough to matter, only while the Wilds are in sight.
	local wanted = math.abs(eye.X) < Config.HALF + reach.far and math.abs(eye.Z) < Config.HALF + reach.far
	-- From up on the islands nobody can count leaves on the ground.
	local high = eye.Y > Config.SEA + 330
	if wanted then
		local n = math.ceil(reach.far / CELL)
		local cx, cz = math.floor(eye.X / CELL), math.floor(eye.Z / CELL)
		local found: { Cell } = {}
		for x = cx - n, cx + n do
			for z = cz - n, cz + n do
				local name = `{x},{z}`
				local cell = cells[name]
				if not cell and math.sqrt(((x + 0.5) * CELL - eye.X) ^ 2 + ((z + 0.5) * CELL - eye.Z) ^ 2) < reach.far and Land.inside((x + 0.5) * CELL, (z + 0.5) * CELL) then
					local fresh: Cell = { x = x * CELL, z = z * CELL, plants = Grove.cell(x, z), folder = nil, detail = -1 }
					cells[name] = fresh
					cell = fresh
				end
				if cell then
					table.insert(found, cell)
				end
			end
		end
		table.sort(found, function(a, b)
			return distance(a) < distance(b)
		end)
		for _, cell in found do
			local d = distance(cell)
			-- A little slack either way, so walking along a border doesn't flicker.
			local rich = cell.detail >= 4
			local small = cell.detail >= 0 and cell.detail % 2 == 1
			local near = not high and d < reach.near + (if rich then 30 else 0)
			plantCell(cell, if near then 2 else 1, not high and d < reach.small + (if small then 30 else 0))
		end
	end
	for name, cell in table.clone(cells) do
		if not wanted or distance(cell) > reach.far + 60 then
			dropCell(name, cell)
		end
	end
	for part, mark in table.clone(marks) do
		if not part.Parent or not part:IsDescendantOf(Workspace) then
			growMark(mark, 0)
			marks[part] = nil
		else
			local d = (part.Position - eye).Magnitude / mark.reach
			growMark(mark, if d > reach.marks + (if mark.detail > 0 then 40 else 0) then 0 elseif d < reach.near + (if mark.detail == 2 then 20 else 0) then 2 else 1)
		end
	end
end

-- Works through the waiting list. One mesh the first time can take several frames, so
-- it runs in its own thread and this just wakes it.
local working = false
function Flora.step()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	eye = camera.CFrame.Position
	local now = os.clock()
	if now > nextLook then
		nextLook = now + 0.4
		look()
	end
	if working or head > #queue then
		return
	end
	working = true
	task.spawn(function()
		local began = os.clock()
		while head <= #queue and os.clock() - began < BUDGET do
			local job = queue[head]
			queue[head] = false :: any
			head += 1
			job()
		end
		if head > #queue then
			queue, head = {}, 1
		end
		working = false
	end)
end

function Flora.waiting(): number
	return #queue - head + 1
end

function Flora.start()
	folder = Instance.new("Folder")
	folder.Name = "Flora"
	folder.Parent = Workspace
	local function add(part: Instance)
		if part:IsA("BasePart") and not marks[part] then
			marks[part] = {
				part = part,
				detail = 0,
				made = {},
				kind = (part:GetAttribute("Kind") :: string?) or "bush",
				scale = (part:GetAttribute("Scale") :: number?) or 1,
				reach = (part:GetAttribute("Reach") :: number?) or 1, -- landmarks show from further off
			}
		end
	end
	for _, part in CollectionService:GetTagged("Flora") do
		add(part)
	end
	CollectionService:GetInstanceAddedSignal("Flora"):Connect(add)
end

return Flora
