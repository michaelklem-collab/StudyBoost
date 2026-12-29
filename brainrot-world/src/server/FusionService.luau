--!nonstrict
-- The fusion machine. The client only says which two creatures and which recipe it was shown;
-- everything else is looked up and checked here. Using up the two creatures and handing over the
-- new one is a single transaction, so there is no moment in between.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local FusionConfig = require(Config.FusionConfig)
local WorldConfig = require(Config.WorldConfig)
local MutationConfig = require(Config.MutationConfig)
local EventConfig = require(Config.EventConfig)
local Creatures = require(script.Parent.CreatureService)
local Data = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)
local Quests = require(script.Parent.RewardService)
local F = {}

-- what stops this fusion, or nil. d is the player's document
function F.check(d, a: string, b: string, recipeId: string)
	if a == b then
		return nil, "Pick two different creatures."
	end
	local ca, cb = d.creatures[a], d.creatures[b]
	if not ca or not cb then
		return nil, "You do not have both creatures any more."
	end
	if ca.lock or cb.lock then
		return nil, "One of them is locked."
	end
	local r = FusionConfig.find(ca.id, cb.id)
	if not r then
		return nil, "These two do not mix."
	end
	if r.RecipeId ~= recipeId then
		return nil, "That is not what these two make. Please look again."
	end
	if EconomyConfig.level(d.xp) < r.RequiredLevel then
		return nil, "You need level " .. r.RequiredLevel .. "."
	end
	for m, n in r.RequiredMaterials do
		if (d.mats[m] or 0) < n then
			return nil, string.format("You need %d more %s.", n - (d.mats[m] or 0), EconomyConfig.MATERIAL[m].Name)
		end
	end
	local cost = EventConfig.cost(r)
	if d.coins < cost then
		return nil, string.format("You need %d more Meme Coins.", cost - d.coins)
	end
	return r, nil
end

local function fuse(player, a: string, b: string, recipeId: string, nonce: string)
	if Security.distance(player, WorldConfig.LAB.Position) > WorldConfig.LAB_RANGE then
		return false, "Come closer to the fusion machine."
	end
	local fresh = false
	local skins
	local ok, res = Data.transact(player, nonce, function(d)
		local r, why = F.check(d, a, b, recipeId)
		if not r then
			return false, why
		end
		fresh = true
		skins = { [1] = d.creatures[a].skin or "", [2] = d.creatures[b].skin or "" }
		local skin = MutationConfig.keep(d.creatures[a].skin, d.creatures[b].skin)
		Data.take(d, a)
		Data.take(d, b)
		d.coins -= EventConfig.cost(r)
		for m, n in r.RequiredMaterials do
			d.mats[m] -= n
		end
		local uid = Data.give(d, r.OutputCreature, skin)
		d.recipes[r.RecipeId] = (d.recipes[r.RecipeId] or 0) + 1
		d.stats.fused += 1
		local out = Creatures.gained(d, r.OutputCreature, EconomyConfig.FUSE_XP[CreatureConfig[r.OutputCreature].Rarity], skin)
		Quests.bump(d, "fuse")
		if out.new then
			Quests.bump(d, "discover")
		end
		out.uid, out.recipe = uid, r.RecipeId
		return true, out
	end)
	if ok and fresh then
		Data.saveSoon(player)
		local r = FusionConfig[recipeId]
		ReplicatedStorage.Remotes.Notify:FireAllClients("Fusion", player.UserId, player.DisplayName, r.InputCreatureA, r.InputCreatureB, r.OutputCreature, skins)
	end
	return ok, res
end

function F.start()
	Security.on("Fuse", { "uid", "uid", "id", "nonce" }, fuse, 1, 3)
end

return F
