--!nonstrict
-- One place that owns every remote. Server creates them, clients wait for them.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = {}

local SPEC = {
	Action = "RemoteEvent", -- client -> server: discrete requests
	Event = "RemoteEvent", -- server -> client: discrete events
	Fire = "UnreliableRemoteEvent", -- client -> server: gun rounds
	Shots = "UnreliableRemoteEvent", -- server -> client: other people's rounds + impacts
	Input = "UnreliableRemoteEvent", -- client -> server: pose of my vehicle (turret, surfaces)
	Pose = "UnreliableRemoteEvent", -- server -> client: packed poses of all vehicles
	Missiles = "UnreliableRemoteEvent", -- server -> client: missile snapshots
}

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Net") or Instance.new("Folder")
	folder.Name = "Net"
	for name, class in SPEC do
		if not folder:FindFirstChild(name) then
			local r = Instance.new(class)
			r.Name = name
			r.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Net")
end
for name in SPEC do
	Net[name] = folder:WaitForChild(name)
end

-- Vehicle pose: id u16, turret yaw i16, gun pitch i8, throttle u8, pitch/roll/yaw i8, flags u8, rpm u8 = 11 bytes
Net.POSE = 11
local function i8(v)
	return math.clamp(math.floor(v * 127 + 0.5), -127, 127)
end
function Net.writePose(b, o, id, p)
	buffer.writeu16(b, o, id)
	buffer.writei16(b, o + 2, math.clamp(math.floor((p.yaw or 0) * 10000), -32767, 32767))
	buffer.writei8(b, o + 4, i8((p.elev or 0) / 1.6))
	buffer.writeu8(b, o + 5, math.clamp(math.floor((p.throttle or 0) * 200 + 0.5), 0, 255))
	buffer.writei8(b, o + 6, i8(math.clamp(p.pitch or 0, -1, 1)))
	buffer.writei8(b, o + 7, i8(math.clamp(p.roll or 0, -1, 1)))
	buffer.writei8(b, o + 8, i8(math.clamp(p.rudder or 0, -1, 1)))
	buffer.writeu8(b, o + 9, p.flags or 0)
	buffer.writeu8(b, o + 10, math.clamp(math.floor((p.rpm or 0) * 255), 0, 255))
end
function Net.readPose(b, o)
	return buffer.readu16(b, o), {
		yaw = buffer.readi16(b, o + 2) / 10000,
		elev = buffer.readi8(b, o + 4) / 127 * 1.6,
		throttle = buffer.readu8(b, o + 5) / 200,
		pitch = buffer.readi8(b, o + 6) / 127,
		roll = buffer.readi8(b, o + 7) / 127,
		rudder = buffer.readi8(b, o + 8) / 127,
		flags = buffer.readu8(b, o + 9),
		rpm = buffer.readu8(b, o + 10) / 255,
	}
end
Net.FLAG = { gear = 1, brake = 2, flaps = 4, lights = 8, firing = 16 }
return Net
