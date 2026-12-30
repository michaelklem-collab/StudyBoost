--!nonstrict
-- Block maps have no flight line to show things on. This is a small floating island of blocks high
-- above the arena: the deploy screen hangs its weapons there, and the winners stand on it.
local Players = game:GetService("Players")
local S = {}
local model = nil :: any
S.AT = CFrame.new(0, 150, 0)
local rgb = Color3.fromRGB
local TONE = {
	temperate = { rgb(98, 190, 84), rgb(84, 172, 74), rgb(150, 106, 70) },
	desert = { rgb(240, 212, 148), rgb(228, 196, 130), rgb(196, 146, 92) },
	snow = { rgb(240, 247, 255), rgb(222, 234, 250), rgb(128, 146, 176) },
	steppe = { rgb(168, 174, 184), rgb(150, 156, 168), rgb(96, 102, 118) },
}

function S.show(biome: string)
	if model then
		return
	end
	local c = TONE[biome] or TONE.temperate
	model = Instance.new("Model")
	model.Name = "SkyIsland"
	local function block(size: Vector3, at: Vector3, color)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material, p.Size, p.CFrame, p.Color = Enum.Material.SmoothPlastic, size, S.AT * CFrame.new(at), color
		p.Parent = model
	end
	-- rows of blocks, each a little smaller the further down
	local LAYERS = { { 13, 9, 1 }, { 13, 9, 3 }, { 11, 7, 3 }, { 8, 5, 3 }, { 5, 3, 3 }, { 2, 1, 3 } }
	for l, q in LAYERS do
		for i = -q[2], q[2] do
			local cut = math.floor((math.abs(i) / (q[2] + 1)) ^ 2 * q[1] * 0.7) + (i * 7 + l * 3) % 2
			local w = (q[1] - cut) * 2 + 1
			if w > 0 then
				local tone = if l == 1 then c[1 + i % 2] else c[3]:Lerp(Color3.new(), l * 0.035 + (i % 2) * 0.03)
				block(Vector3.new(w * 3, 3, 3), Vector3.new((i * 5 + l) % 2 * 1.5, 1.5 - l * 3, i * 3), tone)
			end
		end
	end
	model.Parent = workspace
end
function S.hide()
	if model then
		model:Destroy()
		model = nil
	end
end
function S.on(): boolean
	return model ~= nil
end
_ = Players
return S
