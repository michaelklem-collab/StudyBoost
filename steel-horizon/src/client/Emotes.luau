--!nonstrict
-- Gestures, and how a player's arms carry a weapon. Everything is computed from the clock, so
-- every machine sees the same movement and no animation has to be uploaded.
local Gear = require(game:GetService("ReplicatedStorage").Shared.Defs.Gear)
local E = {}
local A, sin, cos, abs, min = CFrame.Angles, math.sin, math.cos, math.abs, math.min

-- joints of either kind of character (R6 and R15), found once
local rigs = setmetatable({}, { __mode = "k" }) :: any
local WANT = { RightShoulder = true, LeftShoulder = true, RightHip = true, LeftHip = true, Neck = true, RootJoint = true, Root = true, RightElbow = true, LeftElbow = true, RightKnee = true, LeftKnee = true, Waist = true }
local function rig(char)
	local r = rigs[char]
	if not r or not r.RightShoulder or not r.RightShoulder.Parent then
		r = {}
		for _, m in char:GetDescendants() do
			local n = m:IsA("Motor6D") and (string.gsub(m.Name, " ", ""))
			if n and WANT[n] then
				r[if n == "RootJoint" then "Root" else n] = m
			end
		end
		rigs[char] = r
	end
	return r
end
-- turn: a rotation in the axes of the body (x right, y up, -z ahead), whatever the joint's own are
local function set(m, turn: CFrame, move: Vector3?)
	if m then
		local own = m.C0.Rotation
		m.Transform = own:Inverse() * (if move then CFrame.new(move) else CFrame.identity) * turn * own
	end
end

-- name -> function(t): right arm, left arm, right leg, left leg, neck, body turn, body offset, elbows, knees
local MOVES = {
	wave = function(t)
		return A(2.75, 0, -0.35 + sin(t * 9) * 0.45), A(0.1, 0, -0.1), nil, nil, A(0, 0, 0.08 * sin(t * 4))
	end,
	salute = function(t)
		local k = min(t / 0.25, 1)
		return A(2.0 * k, 0, 0.75 * k), A(0, 0, 0.02), nil, nil, A(0.04, 0, 0), nil, nil, 1.5 * k
	end,
	cheer = function(t)
		local j = abs(sin(t * 7))
		return A(2.9, 0, -0.25 - j * 0.2), A(2.9, 0, 0.25 + j * 0.2), A(-j * 0.3, 0, 0), A(-j * 0.3, 0, 0), A(0.2, 0, 0), nil, Vector3.new(0, j * 1.1, 0)
	end,
	point = function(t)
		local k = min(t / 0.2, 1)
		return A(1.6 * k, 0, -0.1), A(0.2, 0, 0.3), A(0.25, 0, 0), A(-0.2, 0, 0), nil, A(0, 0.2, 0)
	end,
	flex = function(t)
		local k = 0.9 + sin(t * 6) * 0.1
		return A(0, 0, -1.55 * k), A(0, 0, 1.55 * k), nil, nil, A(0, sin(t * 2) * 0.6, 0), nil, nil, 2.0, nil, true
	end,
	dance = function(t)
		local s, c = sin(t * 7), cos(t * 7)
		return A(1.2 + s * 0.9, 0, -0.3), A(1.2 - s * 0.9, 0, 0.3), A(0.55 * s, 0, 0.12), A(-0.55 * s, 0, -0.12), A(0.1 * c, 0.3 * s, 0), A(0, 0.35 * s, 0), Vector3.new(0, abs(c) * 0.4, 0), 1, 0.6
	end,
	spin = function(t)
		return A(0, 0, -1.5), A(0, 0, 1.5), A(0.12, 0, 0), A(-0.12, 0, 0), nil, A(0, t * 9, 0)
	end,
	pushups = function(t)
		local d = 0.5 + sin(t * 5) * 0.5
		return A(1.5, 0, -0.2), A(1.5, 0, 0.2), A(0.05, 0, 0), A(0.05, 0, 0), A(0.5, 0, 0), A(-1.45, 0, 0), Vector3.new(0, -1.6 - d * 0.55, 0), d * 1.1
	end,
	sit = function(t)
		return A(0.75, 0, -0.1), A(0.75, 0, 0.1), A(1.5, 0, 0.18), A(1.5, 0, -0.18), A(sin(t) * 0.08, sin(t * 0.6) * 0.4, 0), nil, Vector3.new(0, -1.75, 0), 0.5, 0.5
	end,
}
for _, it in Gear.EMOTES do
	assert(MOVES[it.id], "no movement for the emote " .. it.id)
end

local began = setmetatable({}, { __mode = "k" }) :: any
function E.play(char, id: string)
	local r = rig(char)
	local f = MOVES[id]
	if not f then
		return
	end
	local b = began[char]
	if not b or b.id ~= id or os.clock() - b.seen > 0.3 then
		b = { id = id, from = os.clock() }
		began[char] = b
	end
	b.seen = os.clock()
	local ra, la, rl, ll, neck, body, move, elbow, knee = f(os.clock() - b.from)
	local none = CFrame.identity
	set(r.RightShoulder, ra or none)
	set(r.LeftShoulder, la or none)
	set(r.RightHip, rl or none)
	set(r.LeftHip, ll or none)
	set(r.Neck, neck or none)
	set(r.Waist, none)
	set(r.Root, body or none, move)
	if r.RightElbow then -- the bend belongs to the lower arm where there is one
		set(r.RightElbow, A(elbow or 0, 0, 0))
		set(r.LeftElbow, A(if id == "salute" then 0 else elbow or 0, 0, 0))
		set(r.RightKnee, A(-(knee or 0), 0, 0))
		set(r.LeftKnee, A(-(knee or 0), 0, 0))
	end
end

-- the legs of somebody who crouches (1) or slides (2)
local bent = setmetatable({}, { __mode = "k" }) :: any
local function stance(char, r)
	local low = char:GetAttribute("Low")
	if low == 2 then
		set(r.Root, A(0.55, 0, 0), Vector3.new(0, -1.7, 0))
		set(r.RightHip, A(0.95, 0, 0.06))
		set(r.LeftHip, A(0.35, 0, -0.1))
		set(r.Neck, A(-0.5, 0, 0))
	elseif low == 1 then
		local v = char.PrimaryPart and char.PrimaryPart.AssemblyLinearVelocity or Vector3.zero
		local s = sin(os.clock() * 9) * min(Vector3.new(v.X, 0, v.Z).Magnitude / 10, 1) * 0.4
		set(r.Root, A(-0.18, 0, 0), Vector3.new(0, -1.15, 0))
		set(r.RightHip, A(1.35 + s, 0, 0.1))
		set(r.LeftHip, A(if r.LeftKnee then 1.1 - s else -0.5 - s, 0, -0.1))
		set(r.RightKnee, A(-1.5, 0, 0))
		set(r.LeftKnee, A(-1.5, 0, 0))
	elseif bent[char] then
		set(r.Root, CFrame.identity)
	end
	bent[char] = low ~= nil
end

-- blow: 0 to 1 through a swing of the blade
function E.carry(char, blow: number?, chute: boolean)
	local r = rig(char)
	stance(char, r)
	if chute then
		set(r.RightShoulder, A(2.8, 0, -0.25))
		set(r.LeftShoulder, A(2.8, 0, 0.25))
		return
	end
	if blow then
		local k = if blow < 0.4 then blow / 0.4 else 1 - (blow - 0.4) / 0.6
		set(r.RightShoulder, A(1.2 + k * 0.9, k * 1.1 - 0.4, 0))
		set(r.LeftShoulder, A(0.4, 0, 0.2))
	elseif char:GetAttribute("Loading") then -- the left hand goes to the belt and back
		local s = sin(os.clock() * 7)
		set(r.RightShoulder, A(1.3, 0, -0.2))
		set(r.LeftShoulder, A(0.95 + s * 0.4, 0, 0.6 + s * 0.1))
	else
		set(r.RightShoulder, A(1.45, 0, -0.12))
		set(r.LeftShoulder, A(1.35, 0, 0.55))
	end
	if r.RightElbow then
		set(r.RightElbow, CFrame.identity)
		set(r.LeftElbow, CFrame.identity)
	end
end

return E
