--!nonstrict
-- Quests, the daily gift and gifts for time played. bump() is called by the other services from
-- inside their transactions, so a quest can only move when the thing really happened.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local EconomyConfig = require(Config.EconomyConfig)
local RewardConfig = require(Config.RewardConfig)
local Data = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)
local R: any = { gained = nil }

function R.bump(d, kind: string, n: number?)
	for _, q in d.quests do
		local info = RewardConfig.QUEST[q.id]
		if info.Kind == kind then
			q.n = math.min(info.Need, q.n + (n or 1))
		end
	end
end
-- hands over Coins, XP, materials. Returns what was given, for the client to show
function R.pay(d, gift)
	local out = { Coins = gift.Coins or 0 }
	d.coins += out.Coins
	for _, m in EconomyConfig.MATERIALS do
		if (gift[m] or 0) > 0 then
			d.mats[m] += gift[m]
			out[m] = gift[m]
		end
	end
	if gift.XP then
		out.xp = gift.XP
		out.level = Data.xp(d, gift.XP)
	end
	return out
end
local function another(d): string
	local level = EconomyConfig.level(d.xp)
	local free = {}
	for _, q in RewardConfig.QUESTS do
		local taken = q.Level > level
		for _, mine in d.quests do
			taken = taken or mine.id == q.Id or RewardConfig.QUEST[mine.id].Kind == q.Kind
		end
		if not taken then
			table.insert(free, q.Id)
		end
	end
	return free[math.random(#free)]
end
local function claim(player, i: number)
	return Data.transact(player, nil, function(d)
		local q = d.quests[i]
		local info = q and RewardConfig.QUEST[q.id]
		if not info then
			return false, "Bad request."
		elseif q.n < info.Need then
			return false, "Not finished yet."
		end
		local gift = table.clone(info)
		gift.Coins = RewardConfig.pay(info.Coins, (EconomyConfig.level(d.xp)))
		local out = R.pay(d, gift)
		d.stats.quests += 1
		d.quests[i] = { id = another(d), n = 0 }
		return true, out
	end)
end
local function swap(player, i: number)
	return Data.transact(player, nil, function(d)
		local q = d.quests[i]
		if not q or q.n >= RewardConfig.QUEST[q.id].Need then
			return false, "Take your reward first."
		end
		d.quests[i] = { id = another(d), n = 0 }
		return true
	end)
end

function R.today(): number
	return os.time() // 86400
end
local function daily(player)
	return Data.transact(player, nil, function(d)
		local today = R.today()
		if d.daily.day >= today then
			return false, "Come back tomorrow for the next gift!"
		end
		local streak = if d.daily.day == today - 1 then d.daily.streak + 1 else 1
		local gift = RewardConfig.DAILY[(streak - 1) % #RewardConfig.DAILY + 1]
		if gift.Creature and Data.count(d.creatures) >= EconomyConfig.BAG then
			return false, "Make room in your bag first: there is a creature in this gift."
		end
		d.daily = { day = today, streak = streak }
		local out = R.pay(d, gift)
		if gift.Creature then
			local uid = Data.give(d, gift.Creature, gift.Skin)
			out.friend = R.gained(d, gift.Creature, 20, gift.Skin)
			out.friend.uid = uid
		end
		out.streak = streak
		return true, out
	end)
end
local function gift(player)
	return Data.transact(player, nil, function(d)
		local g = RewardConfig.GIFTS[d.gifts.got + 1]
		if d.gifts.day ~= R.today() or not g then
			return false, "No more gifts today."
		elseif d.gifts.secs < g.At * 60 then
			return false, "Not yet. Keep playing!"
		end
		d.gifts.got += 1
		return true, R.pay(d, g)
	end)
end

function R.start(gained)
	R.gained = gained -- from the CreatureService, which already needs this one
	Security.on("Quest", { "int" }, claim, 2, 3)
	Security.on("SwapQuest", { "int" }, swap, 0.5, 3)
	Security.on("Daily", {}, daily, 1, 2)
	Security.on("Gift", {}, gift, 1, 2)
	task.spawn(function()
		while true do
			local dt = task.wait(1)
			for _, player in Players:GetPlayers() do
				player:SetAttribute("Played", math.floor(Data.played(player, dt, R.today())))
				player:SetAttribute("Today", R.today())
			end
		end
	end)
end

return R
