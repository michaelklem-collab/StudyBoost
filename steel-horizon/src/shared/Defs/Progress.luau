--!strict
-- Levels: how much experience each one takes and what it brings. Every point scored is a point
-- of experience; the server counts (Profile), the client only draws the bar.
local P = {}
P.MAX = 100
P.STREAK_BONUS = 10 -- extra points per elimination in a row, up to five of them
P.ASSIST = { foot = 15, vehicle = 50 }
P.MATCH = 150 -- experience for playing a battle to its end, on top of what was scored
P.WIN = 350

-- from this level to the next
function P.need(level: number): number
	return 600 + (level - 1) * 150
end

-- experience -> level, how far into it, how much it takes
function P.at(xp: number): (number, number, number)
	local level = 1
	local left = math.max(0, xp)
	while level < P.MAX and left >= P.need(level) do
		left -= P.need(level)
		level += 1
	end
	return level, left, P.need(level)
end

-- all experience needed to reach a level
function P.total(level: number): number
	local n = 0
	for i = 1, math.min(level, P.MAX) - 1 do
		n += P.need(i)
	end
	return n
end

-- everything earned is multiplied by this: two per cent more with every level, up to double
function P.multiplier(level: number): number
	return 1 + math.min(level - 1, 50) * 0.02
end

-- credits for reaching a level, and at some of them a free vehicle of the given tier
function P.reward(level: number): number
	return 200 + level * 25
end
P.VEHICLE = { [5] = 1, [12] = 2, [22] = 3, [35] = 4, [50] = 5 } :: { [number]: number }

-- a rank to go with the number
local RANKS = { { 1, "Recruit" }, { 4, "Private" }, { 8, "Corporal" }, { 13, "Sergeant" }, { 20, "Staff Sergeant" }, { 28, "Lieutenant" }, { 37, "Captain" }, { 47, "Major" }, { 58, "Colonel" }, { 70, "Brigadier" }, { 85, "General" }, { 100, "Marshal" } } :: { { any } }
function P.rank(level: number): string
	local name = "Recruit"
	for _, r in RANKS do
		if level >= r[1] then
			name = r[2]
		end
	end
	return name
end

return P
