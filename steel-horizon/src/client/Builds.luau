--!nonstrict
-- What players build with the hammer: pieces grow out of the ground part by part, and the heads
-- of turrets turn to where the server says they are looking.
local CollectionService = game:GetService("CollectionService")
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local B = {}
local TIME = 0.75 -- seconds for one part; the whole piece takes about twice that
local rising = {} -- {part, cf, size, from}
local turrets = {}

local function add(model)
	if turrets[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local pivot, home = model:GetAttribute("Pivot"), model:GetAttribute("Home")
	if not pivot or not home then
		return
	end
	local t = { pivot = pivot, parts = {}, yaw = home, pitch = 0 }
	local base = CFrame.new(pivot) * CFrame.Angles(0, home, 0)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Head") then
			table.insert(t.parts, { part = p, off = base:Inverse() * p.CFrame })
		end
	end
	turrets[model] = t
end
for _, m in CollectionService:GetTagged("Turret") do
	task.defer(add, m)
end
CollectionService:GetInstanceAddedSignal("Turret"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Turret"):Connect(function(m)
	turrets[m] = nil
end)

-- id is "" when something was only mended
function B.built(pos: Vector3, id: string, model)
	Fx.burst("concrete", Fx.facing(pos), 1, 1.6)
	Audio.at("cannon125", pos, 0.22, if id == "" then 1.5 else 2.1, 220)
	if id == "" or typeof(model) ~= "Instance" or not model.Parent or (workspace.CurrentCamera.CFrame.Position - pos).Magnitude > 700 then
		return
	end
	if model:GetAttribute("Turret") then
		add(model) -- remember how the head stands before it starts to grow
	end
	local parts, low, high = {}, math.huge, -math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			low, high = math.min(low, p.Position.Y), math.max(high, p.Position.Y)
		end
	end
	for _, p in parts do -- from the bottom up
		local k = if high > low then (p.Position.Y - low) / (high - low) else 0
		table.insert(rising, { part = p, cf = p.CFrame, size = p.Size, from = os.clock() + k * 0.8 })
		p.CFrame, p.Size = p.CFrame - Vector3.new(0, 5, 0), p.Size * 0.2
	end
	for i = 1, 3 do
		task.delay(i * 0.4, function()
			Fx.burst("concrete", Fx.facing(pos + Vector3.new(0, i, 0)), 1, 0.7)
			Audio.at("cannon125", pos, 0.16, 2.2 + i * 0.2, 180)
		end)
	end
end

function B.update(dt: number)
	local busy = {}
	for i = #rising, 1, -1 do
		local r = rising[i]
		local k = math.clamp((os.clock() - r.from) / TIME, 0, 1)
		if not r.part.Parent or k >= 1 then
			r.part.CFrame, r.part.Size = r.cf, r.size
			table.remove(rising, i)
		else
			local s = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2 -- a little past the mark and back
			busy[r.part] = true
			r.part.CFrame = r.cf - Vector3.new(0, 5 * (1 - k) ^ 3, 0)
			r.part.Size = r.size * math.max(s, 0.05)
		end
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	for model, t in turrets do
		if (t.pivot - cam).Magnitude < 1400 then
			local dy = (model:GetAttribute("Yaw") or t.yaw) - t.yaw
			dy = (dy + math.pi) % (2 * math.pi) - math.pi
			local dp = (model:GetAttribute("Pitch") or 0) - t.pitch
			if math.abs(dy) + math.abs(dp) > 0.002 or t.moved then
				t.moved = math.abs(dy) + math.abs(dp) > 0.002
				t.yaw += dy * math.min(1, dt * 11)
				t.pitch += dp * math.min(1, dt * 11)
				local cf = CFrame.new(t.pivot) * CFrame.Angles(0, t.yaw, 0) * CFrame.Angles(t.pitch, 0, 0)
				for _, h in t.parts do
					if h.part.Parent and not busy[h.part] then
						h.part.CFrame = cf * h.off
					end
				end
			end
		end
	end
end
return B
