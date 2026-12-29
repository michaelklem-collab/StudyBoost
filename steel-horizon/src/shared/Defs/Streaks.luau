--!strict
-- Rewards for eliminations in a row without dying. A reward stays with the player until it is
-- used; after that the same kind needs some time before it can be called again.
local S = {}
S.LIST = {
	{ id = "Recon", name = "Recon sweep", at = 3, cool = 45, time = 20, aimed = false, text = "Shows every enemy to your team for 20 seconds" },
	{ id = "Airstrike", name = "Airstrike", at = 5, cool = 75, time = 8, aimed = true, text = "Jets drop a line of bombs where you aim" },
	{ id = "Gunship", name = "Gunship", at = 8, cool = 120, time = 28, aimed = true, text = "A heavy helicopter circles the spot and shoots what it sees" },
	{ id = "Barrage", name = "Artillery barrage", at = 12, cool = 150, time = 16, aimed = true, text = "Thirty heavy shells on the area you mark" },
} :: { { id: string, name: string, at: number, cool: number, time: number, aimed: boolean, text: string } }
S.BY = {} :: { [string]: any }
for _, s in S.LIST do
	S.BY[s.id] = s
end
S.REACH = 1400 -- how far away a target may be

-- the gunship's place t seconds after it was called: the server and every client agree on it
S.RADIUS, S.HEIGHT = 250, 210
function S.orbit(centre: Vector3, t: number): CFrame
	local a = t * 0.24
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	-- it comes in from far away and leaves the same way
	local far = math.max(0, 3 - t) * 260 + math.max(0, t - 25) * 220
	local p = centre + out * (S.RADIUS + far) + Vector3.new(0, S.HEIGHT + far * 0.12, 0)
	local ahead = Vector3.new(-math.sin(a), 0, math.cos(a))
	return CFrame.lookAt(p, p + ahead) * CFrame.Angles(0, 0, -0.16)
end
return S
