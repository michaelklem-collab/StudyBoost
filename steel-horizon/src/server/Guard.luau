--!nonstrict
-- Watches soldiers on foot. Their own machine moves them, so the server checks that nobody runs,
-- flies or jumps from place to place faster than legs can carry him; vehicles have the same kind
-- of check in VehicleService, shots and building in WeaponService and Works.
local Players = game:GetService("Players")
local Vehicles = require(script.Parent.VehicleService)
local G = {}
local STEP = 0.5
local RUN = 33 -- the fastest run is 32.9 studs/s, a slide a little more for a moment
local last = {} -- [player] = {char, pos, good, strikes, from}
G.caught = 0

-- the player was moved by the server: start measuring again
function G.forgive(player)
	last[player] = nil
end

local acc = 0
function G.step(dt: number)
	acc += dt
	if acc < STEP then
		return
	end
	local span = acc
	acc = 0
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char.PrimaryPart
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or Vehicles.byPlayer[p] or not p:GetAttribute("Side") then
			last[p] = nil
			continue
		end
		local pos = root.Position
		local r = last[p]
		if not r or r.char ~= char then
			last[p] = { char = char, pos = pos, good = pos, strikes = 0, from = os.clock(), v = root.AssemblyLinearVelocity.Magnitude }
			continue
		end
		local d = pos - r.pos
		r.pos = pos
		if char:GetAttribute("Chute") or os.clock() - r.from < 4 then -- thrown clear of a vehicle, or on the way down
			r.good = pos
			continue
		end
		local flat = Vector3.new(d.X, 0, d.Z).Magnitude / span
		local up = d.Y / span
		-- slopes, lag and moving floors are given plenty of room
		if flat > RUN * 1.9 + 8 or up > 62 or pos ~= pos then
			r.strikes += 1
			if r.strikes >= 2 then
				G.caught += 1
				r.strikes = 0
				root.AssemblyLinearVelocity = Vector3.zero
				char:PivotTo(CFrame.new(r.good + Vector3.new(0, 1, 0)))
				r.pos = r.good
			end
		else
			r.strikes = math.max(0, r.strikes - 0.25)
			if r.strikes < 1 then
				r.good = pos
			end
		end
	end
end
Players.PlayerRemoving:Connect(G.forgive)
return G
