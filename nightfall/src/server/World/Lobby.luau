--!strict
-- The lay-by. A van, a fire, a road nobody uses, and at the end of the track, a gate.
-- It's the safe place. There is one more sleeping bag than there should be.

local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Build)

local rgb = Color3.fromRGB

local Lobby = {}

local ORIGIN = Vector3.new(0, 0, 0)

function Lobby.build(): any
	local b = Build.new(Workspace, ORIGIN, "LayBy")
	b.bed = "layby"
	b:room("layby", -70, -60, 140, 110, "wood", { open = true, h = 60, name = "The Lay-by" })
	local model = b.rooms.layby.model
	local function part(size: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material, turn: number?)
		return b:part(model, size, CFrame.new(ORIGIN + Vector3.new(x, y, z)) * CFrame.Angles(0, math.rad(turn or 0), 0), color, material)
	end
	-- The road, and the bit beside it where people stop.
	part(Vector3.new(220, 0.1, 22), 0, 0.02, 36, rgb(40, 42, 44), Enum.Material.Asphalt)
	part(Vector3.new(64, 0.12, 16), 6, 0.03, 20, rgb(52, 52, 50), Enum.Material.Asphalt)
	for i = -9, 9 do
		part(Vector3.new(6, 0.14, 0.4), i * 12, 0.03, 36, rgb(150, 148, 134), Enum.Material.SmoothPlastic)
	end
	part(Vector3.new(9, 0.1, 44), -22, 0.02, -24, rgb(66, 58, 46), Enum.Material.Ground, 4)
	b:put("van", "layby", 92, 82, 96)
	b:put("campfire", "layby", 70, 56, 0)
	-- A bag for each of the four of you. And that one.
	for i, p in { { 60, 50, 60 }, { 63, 64, 130 }, { 78, 65, -130 }, { 82, 54, -80 }, { 71, 44, 4 } } do
		b:put("sleepingbag", "layby", p[1], p[2], p[3], { color = ({ rgb(60, 80, 90), rgb(96, 60, 44), rgb(70, 84, 56), rgb(84, 66, 88), rgb(150, 60, 44) })[i] })
		b:put("mug", "layby", p[1] + 2.4, p[2] + 1, p[3])
	end
	b:put("crate", "layby", 88, 66, 24, { s = 2 })
	b:put("gate", "layby", 46, 16, 4, { words = "BLACKWATER STATION" })
	b:put("sign", "layby", 32, 24, 30, { y = 4.6, words = "PRIVATE ROAD\nNO THROUGH ROUTE\nNO SIGNAL BEYOND THIS POINT", w = 6, h = 3, size = 26, paper = rgb(150, 142, 112), color = rgb(60, 24, 20) })
	part(Vector3.new(0.3, 4.6, 0.3), -38, 2.3, -35.8, rgb(70, 70, 66), Enum.Material.Metal)
	b:lamp("layby", 50, 90, "post", "layby", "flicker", { y = 15, turn = 180 })
	b:lamp("layby", 104, 90, "post", "layby", "on", { y = 15, turn = 180 })
	b:lamp("layby", 34, 18, "post", "layby", "on", { y = 13, turn = 90 })
	local seed = Random.new(1997)
	for i = 0, 74 do
		local x, z = seed:NextNumber(-104, 104), seed:NextNumber(-96, 74)
		local clear = (math.abs(x) < 34 and z > -18 and z < 26) or (z > 20 and z < 52) or (math.abs(x + 22) < 9 and z < 4 and z > -52)
		if not clear then
			b:put("tree", "layby", x + 70, z + 60, i * 47, { h = seed:NextNumber(20, 40) })
		end
	end
	b.start = CFrame.new(ORIGIN + Vector3.new(2, 0, 12)) * CFrame.Angles(0, 0.3, 0)
	b:finish()
	return b
end

function Lobby.seat(player: Player): CFrame
	local a = (player.UserId % 12) / 12 * math.pi * 2
	return CFrame.lookAt(ORIGIN + Vector3.new(math.cos(a) * 11, 3, -4 + math.sin(a) * 9 + 3), ORIGIN + Vector3.new(0, 3, -4))
end

return Lobby
