--!nonstrict
-- One big thing for the whole server every ten minutes. There is one clock, here; what is on stands
-- in the attributes of ReplicatedStorage.Event (Id, Start, Ends, Next, NextId, Seed, Hp, HpMax,
-- Giant, W1..W8), and the clients draw everything from those.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local EventConfig = require(Config.EventConfig)
local FindConfig = require(Config.FindConfig)
local MutationConfig = require(Config.MutationConfig)
local W = require(Config.WorldConfig)
local Creatures = require(script.Parent.CreatureService)
local Data = require(script.Parent.PlayerDataService)
local Rewards = require(script.Parent.RewardService)
local Security = require(script.Parent.SecurityService)
local E = {}
local box = ReplicatedStorage.Event
local turn = 0 -- which event is running; answers for an old one are ignored
local hits = {} -- [player] = bonks this time
local stars = {} -- [player] = {[star] = true, n}
local bag = {}

local function nextId(): string
	if #bag == 0 then -- all of them once before any comes again
		for _, e in EventConfig.LIST do
			table.insert(bag, math.random(#bag + 1), e.Id)
		end
	end
	return bag[#bag]
end
local function notify(player, ...)
	ReplicatedStorage.Remotes.Notify:FireClient(player, ...)
end

local function stop(won: boolean?)
	local id = box:GetAttribute("Id")
	box:SetAttribute("Id", "")
	box:SetAttribute("Won", won == true)
	turn += 1
	if id == "Giant" then
		for player, n in hits do
			if player.Parent and n >= EventConfig.ENOUGH then
				local ok, res = Data.transact(player, nil, function(d)
					if won then
						Rewards.bump(d, "event")
					end
					local pay = Rewards.pay(d, EventConfig.giantPay(EconomyConfig.level(d.xp), won == true))
					if won then
						pay.egg = Data.egg(d, "Star")
					end
					return true, pay
				end)
				if ok then
					res.won, res.hits = won == true, n
					notify(player, "Giant", res)
				end
			end
		end
	end
end
function E.begin(id: string)
	if EventConfig.now() then
		stop()
	end
	turn += 1
	local mine = turn
	local info = EventConfig[id]
	local now = workspace:GetServerTimeNow()
	table.clear(hits)
	table.clear(stars)
	box:SetAttribute("Seed", math.random(1, 1000))
	box:SetAttribute("Start", now)
	box:SetAttribute("Ends", now + info.Time)
	if id == "Giant" then
		local hp = EventConfig.HP * math.max(1, #Players:GetPlayers())
		box:SetAttribute("Giant", EventConfig.GIANTS[math.random(#EventConfig.GIANTS)])
		box:SetAttribute("HpMax", hp)
		box:SetAttribute("Hp", hp)
	elseif id == "Parade" then
		-- everybody's best one walks along; well known faces fill the gaps
		local list = {}
		for _, p in Players:GetPlayers() do
			local d = Data.data(p)
			local best
			for _, c in if d then d.creatures else {} do
				local function worth(q): number
					return CreatureConfig[q.id].Coins * 10 + (if q.skin then MutationConfig[q.skin].Rank else 0)
				end
				if not best or worth(c) > worth(best) then
					best = c
				end
			end
			if best and #list < EventConfig.WALKERS then
				table.insert(list, best.id .. "|" .. (best.skin or "") .. "|" .. p.DisplayName)
			end
		end
		for _, s in { "Galaxicorn||", "MechaDrake||", "Magmadrake||", "SharkVision||", "AstroCat|Galaxy|", "DJQuack||", "Starjelly||", "Dragonana|Gold|" } do
			if #list < EventConfig.WALKERS then
				table.insert(list, s)
			end
		end
		for i, s in list do
			box:SetAttribute("W" .. i, s)
		end
	end
	box:SetAttribute("Id", id) -- last: now everybody sees it
	if id == "Glitch" then
		for i in Creatures.wild do
			if i % 2 == 0 then
				Creatures.renew(i)
			end
		end
	end
	task.delay(info.Time, function()
		if turn == mine then
			stop(false)
		end
	end)
end

local function bonk(player)
	local e = EventConfig.now()
	local hp = box:GetAttribute("Hp") or 0
	if not e or e.Id ~= "Giant" or hp <= 0 then
		return false, "The giant has gone."
	elseif Security.distance(player, W.ARENA) > EventConfig.BONK_REACH then
		return false, "Get closer to the giant!"
	end
	-- a buddy helps: the rarer, the harder
	local id = player:GetAttribute("Buddy")
	local n = 1 + (if id then CreatureConfig.RANK[CreatureConfig[id].Rarity] * 0.25 else 0)
	hits[player] = (hits[player] or 0) + 1
	hp = math.max(0, hp - n)
	box:SetAttribute("Hp", hp)
	if hits[player] % 10 == 0 then
		Data.transact(player, nil, function(d)
			d.stats.bonks += 10
			return true
		end)
	end
	if hp <= 0 then
		stop(true)
	end
	return true, n
end
local function star(player, i: number)
	local e = EventConfig.now()
	if not e or e.Id ~= "Rainbow" or i < 1 or i > EventConfig.STARS then
		return false, "Gone."
	end
	local mine = stars[player] or { n = 0 }
	stars[player] = mine
	if mine[i] or workspace:GetServerTimeNow() < box:GetAttribute("Start") + EventConfig.starAt(i) - 0.5 or Security.distance(player, W.star(box:GetAttribute("Seed"), i)) > W.STAR_REACH then
		return false, "Not here."
	end
	local ok, res = Data.transact(player, nil, function(d)
		d.stats.stars += 1
		if mine.n + 1 == 5 then
			Rewards.bump(d, "event")
		end
		local pay = Rewards.pay(d, EventConfig.starPay(i, (EconomyConfig.level(d.xp))))
		if mine.n + 1 == FindConfig.STARS then
			pay.egg = Data.egg(d, "Star")
		end
		return true, pay
	end)
	if ok then
		mine[i] = true
		mine.n += 1
	end
	return ok, res
end

function E.start()
	box:SetAttribute("Id", "")
	local now = workspace:GetServerTimeNow()
	box:SetAttribute("Next", now + EventConfig.FIRST)
	box:SetAttribute("NextId", nextId())
	task.spawn(function()
		while true do
			task.wait(0.5)
			local t = workspace:GetServerTimeNow()
			if t >= box:GetAttribute("Next") then
				E.begin(table.remove(bag) or "Rainbow")
				box:SetAttribute("Next", t + EventConfig.EVERY)
				box:SetAttribute("NextId", nextId())
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		hits[player], stars[player] = nil, nil
	end)
	Security.on("Bonk", {}, bonk, 6, 8)
	Security.on("Star", { "int" }, star, 4, 8)
end

return E
