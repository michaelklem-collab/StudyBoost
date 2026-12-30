--!strict
-- What there is to do from day to day: a reward for coming back, three missions a day, three
-- challenges a week, achievements for ever, and mastery of each weapon. The server counts and
-- pays (server/Career); the client draws the same lists from the same numbers.
local C = {}
C.DAY = 86400
export type Mission = { id: string, stat: string, n: number, pay: number, xp: number, text: string }

-- days in a row -------------------------------------------------------------------------------
C.LOGIN = {
	{ credits = 300, xp = 0 },
	{ credits = 450, xp = 0 },
	{ credits = 600, xp = 300 },
	{ credits = 800, xp = 0 },
	{ credits = 1000, xp = 500 },
	{ credits = 1300, xp = 0 },
	{ credits = 2500, xp = 1500 },
}
-- the run a claim today would make: day = today's number, last = day of the last claim
function C.run(day: number, last: number, run: number): number
	return if last == day - 1 then run + 1 elseif last == day then run else 1
end
function C.prize(run: number): { credits: number, xp: number }
	return C.LOGIN[(math.max(run, 1) - 1) % #C.LOGIN + 1]
end

-- missions ---------------------------------------------------------------------------------------
-- stat: a career figure (server/Profile), or "with:" and a weapon category of Defs/Gear
local DAILY: { Mission } = {
	{ id = "kills", stat = "kills", n = 15, pay = 500, xp = 400, text = "Eliminate 15 enemies" },
	{ id = "heads", stat = "headshots", n = 4, pay = 550, xp = 400, text = "Get 4 headshots" },
	{ id = "assists", stat = "assists", n = 5, pay = 450, xp = 350, text = "Help with 5 eliminations" },
	{ id = "wins", stat = "wins", n = 2, pay = 700, xp = 500, text = "Win 2 battles" },
	{ id = "battles", stat = "battles", n = 3, pay = 500, xp = 400, text = "Play 3 battles to the end" },
	{ id = "goals", stat = "objectives", n = 3, pay = 600, xp = 450, text = "Take 3 objectives" },
	{ id = "melee", stat = "melee", n = 1, pay = 450, xp = 300, text = "Get an elimination up close, with your blade" },
	{ id = "blocks", stat = "blocks", n = 250, pay = 450, xp = 300, text = "Break 250 blocks" },
	{ id = "assault", stat = "with:assault", n = 10, pay = 500, xp = 400, text = "10 eliminations with assault rifles" },
	{ id = "smg", stat = "with:smg", n = 6, pay = 500, xp = 400, text = "6 eliminations with submachine guns" },
	{ id = "shotgun", stat = "with:shotgun", n = 5, pay = 550, xp = 400, text = "5 eliminations with shotguns" },
	{ id = "sniper", stat = "with:sniper", n = 4, pay = 600, xp = 450, text = "4 eliminations with sniper rifles" },
	{ id = "pistol", stat = "with:pistol", n = 3, pay = 550, xp = 400, text = "3 eliminations with pistols" },
	{ id = "launcher", stat = "with:launcher", n = 3, pay = 500, xp = 350, text = "3 eliminations with launchers" },
}
local WEEKLY: { Mission } = {
	{ id = "kills", stat = "kills", n = 120, pay = 2500, xp = 2500, text = "Eliminate 120 enemies" },
	{ id = "heads", stat = "headshots", n = 30, pay = 2600, xp = 2500, text = "Get 30 headshots" },
	{ id = "wins", stat = "wins", n = 10, pay = 3000, xp = 3000, text = "Win 10 battles" },
	{ id = "goals", stat = "objectives", n = 18, pay = 2800, xp = 2600, text = "Take 18 objectives" },
	{ id = "assists", stat = "assists", n = 35, pay = 2400, xp = 2200, text = "Help with 35 eliminations" },
	{ id = "blocks", stat = "blocks", n = 3000, pay = 2200, xp = 2000, text = "Break 3,000 blocks" },
	{ id = "daily", stat = "missions", n = 9, pay = 3000, xp = 3000, text = "Finish 9 daily missions" },
	{ id = "melee", stat = "melee", n = 8, pay = 2400, xp = 2200, text = "8 eliminations with your blade" },
	{ id = "sniper", stat = "with:sniper", n = 30, pay = 2600, xp = 2400, text = "30 eliminations with sniper rifles" },
	{ id = "smg", stat = "with:smg", n = 40, pay = 2500, xp = 2300, text = "40 eliminations with submachine guns" },
}
C.PER = 3
-- The three of a day or a week: different for every player, the same wherever it is asked.
function C.pick(kind: string, index: number, userId: number): { Mission }
	local pool = table.clone(if kind == "week" then WEEKLY else DAILY)
	local seed = (index * 7919 + math.abs(userId) % 1000003 * 31 + (if kind == "week" then 17 else 0)) % 2147483647
	local out = {}
	for _ = 1, C.PER do
		seed = (seed * 48271 + 11) % 2147483647
		table.insert(out, (table.remove(pool, seed % #pool + 1) :: any) :: Mission)
	end
	return out
end
-- numbers of the current day and week (weeks begin on Monday, UTC), and when the next one starts
function C.now(t: number): (number, number)
	local day = t // C.DAY
	return day, (day + 3) // 7
end
function C.left(t: number, kind: string): number
	local day, week = C.now(t)
	return (if kind == "week" then (week + 1) * 7 - 3 else day + 1) * C.DAY - t
end

-- achievements -------------------------------------------------------------------------------------
C.FEATS = {
	{ id = "kills", stat = "kills", name = "Fighter", text = "eliminations", steps = { 25, 100, 500, 2000, 10000 } },
	{ id = "heads", stat = "headshots", name = "Sharp eye", text = "headshots", steps = { 10, 75, 400, 1500 } },
	{ id = "wins", stat = "wins", name = "Winner", text = "battles won", steps = { 1, 10, 50, 200 } },
	{ id = "goals", stat = "objectives", name = "Team player", text = "objectives taken", steps = { 5, 50, 250, 1000 } },
	{ id = "assists", stat = "assists", name = "Right-hand man", text = "assists", steps = { 10, 100, 500, 2000 } },
	{ id = "best", stat = "best", name = "Unstoppable", text = "eliminations in a row", steps = { 5, 10, 15, 25 } },
	{ id = "melee", stat = "melee", name = "Up close", text = "eliminations with a blade", steps = { 5, 40, 200 } },
	{ id = "blocks", stat = "blocks", name = "Wrecking crew", text = "blocks broken", steps = { 500, 5000, 25000, 100000 } },
	{ id = "vehicles", stat = "vehicles", name = "Tank hunter", text = "vehicles destroyed", steps = { 5, 50, 250, 1000 } },
	{ id = "built", stat = "built", name = "Builder", text = "pieces built", steps = { 20, 200, 1000 } },
	{ id = "battles", stat = "battles", name = "Veteran", text = "battles played", steps = { 5, 50, 250, 1000 } },
	{ id = "missions", stat = "missions", name = "On duty", text = "missions finished", steps = { 3, 25, 100, 365 } },
	{ id = "master", stat = "mastery", name = "Gunsmith", text = "mastery levels reached", steps = { 5, 25, 60, 150 } },
	{ id = "days", stat = "days", name = "Regular", text = "daily rewards in a row", steps = { 3, 7, 14, 30 } },
}
C.FEAT_PAY = { 300, 800, 2000, 5000, 12000 }
C.FEAT = {} :: { [string]: any }
for _, f in C.FEATS do
	C.FEAT[f.id] = f
end
-- how many steps of an achievement a figure has passed
function C.tier(steps: { number }, value: number): number
	local n = 0
	for i, need in steps do
		if value >= need then
			n = i
		end
	end
	return n
end

-- mastery --------------------------------------------------------------------------------------------
C.MASTERY = { 5, 15, 30, 55, 90, 140, 210, 300, 420, 600 } -- eliminations with one weapon
function C.mastery(kills: number): (number, number, number) -- level, kills at its start, kills for the next
	local l = C.tier(C.MASTERY, kills)
	return l, C.MASTERY[l] or 0, C.MASTERY[l + 1] or C.MASTERY[#C.MASTERY]
end
function C.masteryPay(level: number): number
	return 100 + level * 75
end
return C
