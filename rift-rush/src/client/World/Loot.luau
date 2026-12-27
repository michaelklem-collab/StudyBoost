--!strict
-- Coins, gems and dust. Everyone sees and collects their own, so nobody can steal.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Signal = require(Shared.Lib.Signal)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Movement = require(script.Parent.Movement)
local Fx = require(script.Parent.Fx)

local Loot = {}

-- Fires with (coins, dust) carried whenever the server updates them.
Loot.carried = Signal.new() :: Signal.Signal<number, number>

type Item = { part: Part, pickup: Types.Pickup, phase: number, fly: number? }
local items: { [number]: Item } = {}
local streak, streakAt = 0, 0

local looks: { [string]: { size: Vector3, color: Color3, glow: boolean, shape: Enum.PartType?, tilt: CFrame } } = {
	coin = { size = Vector3.new(0.45, 2, 2), color = Color3.fromRGB(255, 204, 64), glow = false, shape = Enum.PartType.Cylinder, tilt = CFrame.identity },
	gem = { size = Vector3.one * 1.5, color = Color3.fromRGB(255, 84, 160), glow = true, shape = nil, tilt = CFrame.Angles(math.rad(45), 0, math.rad(35)) },
	dust = { size = Vector3.one * 1.3, color = Color3.fromRGB(64, 255, 214), glow = true, shape = Enum.PartType.Ball, tilt = CFrame.identity },
}

local function add(pickup: Types.Pickup)
	if items[pickup.id] then
		return
	end
	local look = looks[pickup.kind]
	items[pickup.id] = {
		part = Fx.part(look.size, CFrame.new(pickup.pos), look.color, look.glow, look.shape),
		pickup = pickup,
		phase = pickup.id * 0.7,
		fly = nil,
	}
end

function Loot.clear()
	for _, item in items do
		item.part:Destroy()
	end
	items = {}
end

function Loot.joined(data: any)
	Loot.clear()
	for _, pickup in data.pickups do
		add(pickup)
	end
	Loot.carried:fire(0, 0)
end

function Loot.step(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = Workspace:GetServerTimeNow()
	local clock = os.clock()
	local root = Movement.root()
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for id, item in items do
		local fly = item.fly
		if fly then
			-- Collected: zip into the player.
			fly += dt * 5
			item.fly = fly
			if fly >= 1 or not root then
				item.part:Destroy()
				items[id] = nil
			else
				table.insert(parts, item.part)
				table.insert(frames, CFrame.new(item.part.Position:Lerp(root.Position, fly)))
			end
		else
			local at = item.pickup.pos
			if (at - eye).Magnitude < 170 then
				local lands = item.pickup.lands
				if lands and lands > now then
					local left = lands - now
					at += Vector3.new(0, left * left * 45, 0)
				else
					at += Vector3.new(0, math.sin(clock * 2.4 + item.phase) * 0.35, 0)
				end
				table.insert(parts, item.part)
				table.insert(frames, CFrame.new(at) * CFrame.Angles(0, clock * 2.2 + item.phase, 0) * looks[item.pickup.kind].tilt)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Loot.start()
	Net.event("Pickups").OnClientEvent:Connect(function(pickups: { Types.Pickup })
		if State.rift then
			for _, pickup in pickups do
				add(pickup)
			end
		end
	end)
	Net.event("PickupTaken").OnClientEvent:Connect(function(ids: { number }, coins: number, dust: number)
		for _, id in ids do
			local item = items[id]
			if item then
				item.fly = 0
				-- Quick pickups climb in pitch, so a good run sounds like one.
				local now = os.clock()
				streak = if now - streakAt < 0.8 then math.min(streak + 1, 14) else 0
				streakAt = now
				Audio.play(if item.pickup.kind == "coin" then "coin" else "gem", 2 ^ (streak / 12))
			end
		end
		Loot.carried:fire(coins, dust)
	end)
end

return Loot
