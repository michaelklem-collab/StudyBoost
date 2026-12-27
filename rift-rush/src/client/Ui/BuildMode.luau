--!strict
-- Decorating: a see-through preview floats in front of you; press PLACE.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Islands)
local Scenery = require(Shared.Lib.Scenery)
local World = script.Parent.Parent.World
local Folk = require(World.Folk)
local Movement = require(World.Movement)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Screen = require(script.Parent.Screen)

local BuildMode = {}

local layer: Frame
local bar: Frame? = nil
local ghost: Model? = nil
local ghostParts: { { part: BasePart, offset: CFrame } } = {}
local current: string? = nil
local turn = 0
local spot = Vector3.zero

local function dropGhost()
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	ghostParts = {}
end

function BuildMode.stop()
	dropGhost()
	current = nil
	if bar then
		bar:Destroy()
		bar = nil
	end
	Hud.building = false
	Hud.hint(nil)
	Hud.refreshMode()
end

-- Plants are drawn from markers, which can't follow you about, so preview a simple one.
local GHOSTS: { [string]: { kind: string, scale: number } } = {
	tree = { kind = "oak", scale = 0.62 },
	blossom = { kind = "blossom", scale = 0.92 },
	palm = { kind = "palm", scale = 0.72 },
	fern = { kind = "fern", scale = 1 },
	flowers = { kind = "flowers", scale = 1 },
	rock = { kind = "rock1", scale = 0.8 },
}

local function makeGhost(id: string)
	dropGhost()
	local model = Instance.new("Model")
	local plain = GHOSTS[id]
	if plain then
		Scenery.sketch[plain.kind](model, CFrame.identity, plain.scale)
	else
		Scenery.props[id](model, CFrame.identity, 1)
	end
	for _, item in model:GetDescendants() do
		for _, tag in CollectionService:GetTags(item) do
			CollectionService:RemoveTag(item, tag)
		end
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.Transparency = math.max(item.Transparency, 0.45)
			table.insert(ghostParts, { part = item, offset = item.CFrame })
		end
	end
	model.Parent = Workspace
	ghost = model
end

-- The nearest decoration you could pick up.
local function nearest(): number?
	local root = Movement.root()
	local island = Workspace:FindFirstChild("Islands")
	local info = Folk.myIsland()
	local mine = if island and info then island:FindFirstChild(`Island{info.Name}`) else nil
	local deco = if mine then mine:FindFirstChild("Deco") else nil
	local best: number?, distance = nil, 11
	if root and deco then
		for _, model in deco:GetChildren() do
			if model:IsA("Model") then
				local d = (model:GetPivot().Position - root.Position).Magnitude
				if d < distance then
					best, distance = model:GetAttribute("Index") :: number?, d
				end
			end
		end
	end
	return best
end

function BuildMode.start(id: string?)
	if not Folk.atHome() then
		State.toast:fire("Go to your own island first", "bad")
		return
	end
	Panels.close()
	BuildMode.stop()
	current = id
	Hud.building = true
	Hud.refreshMode()
	Hud.hint(if id then `Walk to where you want your {Config.decoById[id].name}` else "Stand next to something to pick it up")
	if id then
		makeGhost(id)
	end
	bar = Kit.box({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(640, 84), Parent = layer }, {
		Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center),
	})
	local function button(text: string, color: Color3, order: number, fn: () -> ())
		Kit.button({ Text = text, TextSize = 26, BackgroundColor3 = color, Size = UDim2.fromOffset(150, 78), LayoutOrder = order, Radius = 22, Parent = bar }, fn)
	end
	if id then
		button("PLACE", Kit.color.mint, 1, function()
			if State.ask("PlaceDeco", id, spot.X, spot.Z, turn) then
				local profile = State.profile
				if not profile or (profile.owned.deco[id] or 0) < 1 then
					BuildMode.stop()
				end
			end
		end)
		button("TURN", Kit.color.sky, 2, function()
			turn = (turn + 45) % 360
		end)
	end
	button("PICK UP", Kit.color.sun, 3, function()
		local index = nearest()
		if index then
			State.ask("RemoveDeco", index)
		else
			State.toast:fire("Stand next to a decoration first", "info")
		end
	end)
	button("DONE", Kit.color.grey, 4, BuildMode.stop)
end

function BuildMode.step()
	local info = Folk.myIsland()
	local root = Movement.root()
	local model = ghost
	if not Hud.building then
		return
	end
	if State.rift or not info or not root or not Folk.atHome() then
		BuildMode.stop()
		return
	end
	if model and current then
		local center = info:GetAttribute("Center") :: CFrame
		local ahead = root.Position + root.CFrame.LookVector * (6 + Config.decoById[current].radius)
		local at = center:PointToObjectSpace(ahead)
		spot = Vector3.new(math.round(at.X), 0, math.round(at.Z))
		local base = center * CFrame.new(spot) * CFrame.Angles(0, math.rad(turn), 0)
		for _, entry in ghostParts do
			entry.part.CFrame = base * entry.offset
		end
	end
end

function BuildMode.init()
	layer = Screen.layer("Build", 3)
end

return BuildMode
