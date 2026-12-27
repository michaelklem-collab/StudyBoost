--!strict
-- The only place that gives out or takes away anything a player owns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Formulas = require(Shared.Lib.Formulas)
local Creatures = require(Shared.Config.Creatures)
local Boosts = require(Shared.Config.Boosts)
local Shop = require(Shared.Config.Shop)
local Data = require(script.Parent.Data)
local Analytics = require(script.Parent.Analytics)

local Rewards = {}

function Rewards.toast(player: Player, text: string, kind: string?)
	Net.event("Toast"):FireClient(player, text, kind or "info")
end

function Rewards.coins(player: Player, amount: number, reason: string)
	local profile = Data.get(player)
	if profile and amount ~= 0 then
		profile.coins += amount
		Data.push(player, "coins")
		Analytics.economy(player, "Coins", amount, profile.coins, reason)
	end
end

function Rewards.dust(player: Player, amount: number, reason: string)
	local profile = Data.get(player)
	if profile and amount ~= 0 then
		profile.dust += amount
		Data.push(player, "dust")
		Analytics.economy(player, "Dust", amount, profile.dust, reason)
	end
end

-- Takes both prices or neither.
function Rewards.pay(player: Player, coins: number, dust: number, reason: string): boolean
	local profile = Data.get(player)
	if not profile or profile.coins < coins or profile.dust < dust then
		return false
	end
	Rewards.coins(player, -coins, reason)
	Rewards.dust(player, -dust, reason)
	return true
end

function Rewards.boost(player: Player, id: string, count: number)
	local profile = Data.get(player)
	if profile and Boosts.byId[id] then
		profile.boosts[id] = (profile.boosts[id] or 0) + count
		Data.push(player, "boosts")
	end
end

function Rewards.xp(player: Player, amount: number)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local before = profile.level
	profile.level, profile.xp = Formulas.addXp(profile.level, profile.xp, math.floor(amount), Formulas.xpForLevel)
	for level = before + 1, profile.level do
		local coins = 40 + level * 20
		Rewards.coins(player, coins, "LevelUp")
		-- Every third level comes with a snack to share.
		if level % 3 == 0 then
			local boost = Boosts.list[(level // 3) % #Boosts.list + 1]
			Rewards.boost(player, boost.id, 1)
			Rewards.toast(player, `Level {level}! +{coins} coins and a {boost.name}`, "good")
		else
			Rewards.toast(player, `Level {level}! +{coins} coins`, "good")
		end
	end
	player:SetAttribute("Level", profile.level)
	Data.push(player, "xp", "level")
end

function Rewards.rankXp(player: Player, amount: number)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local before = profile.rank
	profile.rank, profile.rankXp = Formulas.addXp(profile.rank, profile.rankXp, math.floor(amount), Formulas.xpForRank)
	if profile.rank > before then
		Rewards.toast(player, `Portal Rank {profile.rank}!`, "good")
	end
	Data.push(player, "rank", "rankXp")
end

-- Unlocks a cosmetic. Returns whether it is new.
function Rewards.unlock(player: Player, kind: string, id: string): boolean
	local profile = Data.get(player)
	local list = if profile then (profile.owned :: any)[kind] else nil
	if not list or list[id] then
		return false
	end
	list[id] = true
	Data.push(player, "owned")
	return true
end

local function milestones(player: Player, profile: Types.Profile)
	local species = Formulas.speciesCount(profile)
	for _, milestone in Shop.milestones do
		local key = tostring(milestone.species)
		if species >= milestone.species and not profile.milestones[key] then
			profile.milestones[key] = true
			local owned: { [string]: { [string]: boolean } } = profile.owned :: any
			owned[milestone.kind][milestone.id] = true
			if milestone.kind == "title" then
				profile.equipped.title = milestone.id
				player:SetAttribute("Title", milestone.id)
			end
			Rewards.toast(player, `{milestone.species} species! {milestone.text}`, "good")
		end
	end
end

-- Adds a creature to the collection. Returns whether the species is new.
function Rewards.befriend(player: Player, id: string, mut: string): boolean
	local profile = Data.get(player)
	if not profile or not Creatures.byId[id] then
		return false
	end
	local entry = profile.creatures[id]
	local isNew = entry == nil
	local newMut = isNew or not entry.muts[mut]
	if not entry then
		entry = { n = 0, stage = 1, muts = {} }
		profile.creatures[id] = entry
	end
	entry.n += 1
	entry.muts[mut] = (entry.muts[mut] or 0) + 1
	if isNew then
		profile.sinceNew = 0
		milestones(player, profile)
	end
	Data.push(player, "creatures", "owned", "equipped", "milestones")
	if isNew or (newMut and mut ~= "none") then
		Net.event("Discovery"):FireClient(player, id, mut, isNew)
		Analytics.event(player, if isNew then "NewSpecies" else "NewMutation")
	end
	return isNew
end

-- After creatures arrived by trade: celebrate new ones and check the collection rewards.
function Rewards.welcome(player: Player, fresh: { Types.CreatureRef })
	local profile = Data.get(player)
	if not profile then
		return
	end
	milestones(player, profile)
	Data.push(player, "creatures", "companion", "display", "owned", "equipped", "milestones")
	for _, ref in fresh do
		Net.event("Discovery"):FireClient(player, ref.id, ref.mut, true)
	end
end

return Rewards
