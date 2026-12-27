--!strict
-- Daily missions, stats and the daily island bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Config = require(Shared.Config.Missions)
local Daily = require(Shared.Lib.Daily)
local Formulas = require(Shared.Lib.Formulas)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Analytics = require(script.Parent.Analytics)

local Missions = {}

function Missions.today(): Daily.Day
	return Daily.of(Formulas.day(os.time()))
end

-- Swaps in today's missions if the day has changed.
function Missions.refresh(player: Player, profile: Types.Profile)
	local today = Missions.today()
	if profile.daily.day ~= today.day then
		local missions: { Types.MissionState } = {}
		for _, id in today.missions do
			table.insert(missions, { id = id, progress = 0, claimed = false })
		end
		profile.daily = { day = today.day, missions = missions, bonus = false, notes = {}, finds = {} }
		Data.push(player, "daily")
	end
end

-- Counts something the player did, towards lifetime stats and any matching mission.
function Missions.progress(player: Player, stat: string, amount: number)
	local profile = Data.get(player)
	if not profile or amount <= 0 then
		return
	end
	Missions.refresh(player, profile)
	profile.stats[stat] = (profile.stats[stat] or 0) + amount
	local changed = false
	for _, state in profile.daily.missions do
		local mission = Config.byId[state.id]
		if mission and mission.stat == stat and state.progress < mission.goal then
			state.progress = math.min(mission.goal, state.progress + amount)
			changed = true
			if state.progress >= mission.goal then
				Rewards.toast(player, `Mission done: {mission.text}`, "good")
			end
		end
	end
	if changed then
		Data.push(player, "daily")
	end
end

function Missions.claim(player: Player, id: string): string?
	local profile = Data.get(player)
	if not profile then
		return "Not ready yet"
	end
	for _, state in profile.daily.missions do
		local mission = Config.byId[state.id]
		if state.id == id and mission then
			if state.claimed then
				return "Already claimed"
			elseif state.progress < mission.goal then
				return "Not finished yet"
			end
			state.claimed = true
			Rewards.coins(player, mission.coins, "Mission")
			Rewards.dust(player, mission.dust, "Mission")
			Rewards.xp(player, 40)
			if mission.boost then
				Rewards.boost(player, mission.boost, 1)
			end
			Data.push(player, "daily")
			Analytics.event(player, "MissionClaimed")
			return nil
		end
	end
	return "That mission isn't active today"
end

function Missions.claimBonus(player: Player): string?
	local profile = Data.get(player)
	if not profile then
		return "Not ready yet"
	end
	Missions.refresh(player, profile)
	if profile.daily.bonus then
		return "Already opened today"
	end
	profile.daily.bonus = true
	Rewards.coins(player, 100 + profile.level * 10, "DailyBonus")
	Rewards.dust(player, 3, "DailyBonus")
	Data.push(player, "daily")
	return nil
end

return Missions
