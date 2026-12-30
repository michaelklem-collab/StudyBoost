--!nonstrict
-- Daily reward, missions, achievements and weapon mastery on the server. Works on the profile that
-- Profile holds; everything it knows is saved with it. Rules and lists: Defs/Career.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Rules = require(Shared.Defs.Career)
local Gear = require(Shared.Defs.Gear)
local WDefs = require(Shared.Defs.Weapons)
local K = {}
K.pay = nil :: any -- (player, credits, xp): set by Profile
K.clock = os.time -- tests turn it

local CATEGORY = {} -- [weapon name] = "assault"...
for id, it in Gear.WEAPONS do
	CATEGORY[WDefs[id].name] = it.category
end

local function int(n): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, 1e9) else 0
end
local function three(raw)
	local out = {}
	for i = 1, Rules.PER do
		out[i] = if type(raw) == "table" then int(raw[i]) else 0
	end
	return out
end
-- day, week: whose missions these are. dp, wp: how far each one is; -1 below zero is not needed,
-- a finished one stands at its goal. login: {day of the last claim, days in a row}
function K.clean(raw)
	raw = if type(raw) == "table" then raw else {}
	local login = if type(raw.login) == "table" then raw.login else {}
	local d = { day = int(raw.day), week = int(raw.week), dp = three(raw.dp), wp = three(raw.wp), login = { int(login[1]), int(login[2]) }, feats = {}, mast = {} }
	for id, n in if type(raw.feats) == "table" then raw.feats else {} do
		if Rules.FEAT[id] then
			d.feats[id] = math.min(int(n), #Rules.FEAT[id].steps)
		end
	end
	for id, n in if type(raw.mast) == "table" then raw.mast else {} do
		if type(id) == "string" and #id < 40 then
			d.mast[id] = math.min(int(n), #Rules.MASTERY)
		end
	end
	return d
end

-- a new day or week empties its missions
local function turn(c)
	local day, week = Rules.now(K.clock())
	if c.day ~= day then
		c.day, c.dp = day, three(nil)
	end
	if c.week ~= week then
		c.week, c.wp = week, three(nil)
	end
end

local function feats(player, s, stat: string)
	for _, f in Rules.FEATS do
		if f.stat == stat then
			local have = s.data.career.feats[f.id] or 0
			local got = Rules.tier(f.steps, s.data.stats[stat] or 0)
			for step = have + 1, got do
				s.data.career.feats[f.id] = step
				Net.Event:FireClient(player, "Feat", "feat", f.id, step)
				K.pay(player, Rules.FEAT_PAY[step], 0)
			end
		end
	end
end

local function missions(player, s, stat: string, n: number)
	local c = s.data.career
	turn(c)
	for _, kind in { "day", "week" } do
		local at = if kind == "day" then c.dp else c.wp
		for i, m in Rules.pick(kind, c[kind], player.UserId) do
			if m.stat == stat and at[i] < m.n then
				at[i] = math.min(m.n, at[i] + n)
				if at[i] >= m.n then
					Net.Event:FireClient(player, "Feat", kind, i)
					K.pay(player, m.pay, m.xp)
					K.count(player, s, "missions", 1)
				end
			end
		end
	end
end

-- a career figure has moved: s.data.stats already holds the new value where it keeps one
function K.count(player, s, stat: string, n: number)
	if not s.ready then
		return
	end
	if stat == "missions" or stat == "mastery" then
		s.data.stats[stat] = (s.data.stats[stat] or 0) + n
	end
	if n > 0 and stat ~= "best" then
		missions(player, s, stat, n)
	end
	feats(player, s, stat)
end

function K.kill(player, s, name: string)
	if not s.ready then
		return
	end
	local category = CATEGORY[name]
	if not category then
		return
	end
	missions(player, s, "with:" .. category, 1)
	local c = s.data.career
	local have = c.mast[name] or 0
	local level = Rules.mastery(s.data.arms[name] or 0)
	for l = have + 1, level do
		c.mast[name] = l
		Net.Event:FireClient(player, "Feat", "mastery", name, l)
		K.pay(player, Rules.masteryPay(l), 0)
		K.count(player, s, "mastery", 1)
	end
end

-- the reward for being here today
function K.claim(player, s): boolean
	local c = s.data.career
	turn(c)
	if c.login[1] >= c.day then
		return false
	end
	local run = Rules.run(c.day, c.login[1], c.login[2])
	c.login = { c.day, run }
	s.data.stats.days = math.max(s.data.stats.days or 0, run)
	local p = Rules.prize(run)
	Net.Event:FireClient(player, "Feat", "login", run)
	K.pay(player, p.credits, p.xp)
	feats(player, s, "days")
	return true
end

-- after loading: what was reached before these existed is paid now
function K.catchUp(player, s)
	turn(s.data.career)
	for _, f in Rules.FEATS do
		feats(player, s, f.stat)
	end
end
function K.has(s, feat): boolean
	return feat ~= nil and (s.data.career.feats[feat[1]] or 0) >= feat[2]
end
return K
