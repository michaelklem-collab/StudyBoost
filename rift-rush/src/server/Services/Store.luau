--!strict
-- Cosmetics: bought with coins, or with Robux through Developer Products.
-- No random items, and nothing that changes how a run plays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shop = require(Shared.Config.Shop)
local Islands = require(Shared.Config.Islands)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Characters = require(script.Parent.Characters)
local IslandService = require(script.Parent.Islands)

local Store = {}

local RECEIPTS_KEPT = 100

-- What a product name unlocks: which owned list, and which id in it.
local function unlock(product: string): (string?, string?)
	for _, cosmetic in Shop.cosmetics do
		if cosmetic.product == product then
			return cosmetic.kind, cosmetic.id
		end
	end
	for _, theme in Islands.themes do
		if theme.product == product then
			return "theme", theme.id
		end
	end
	return nil, nil
end

function Store.buyWithCoins(player: Player, id: string): string?
	local profile, cosmetic = Data.get(player), Shop.byId[id]
	if not profile or not cosmetic or cosmetic.coins <= 0 then
		return "That can't be bought with coins"
	end
	local owned: { [string]: boolean } = (profile.owned :: any)[cosmetic.kind]
	if owned[id] then
		return "You already have it"
	elseif not Rewards.pay(player, cosmetic.coins, 0, "Cosmetic") then
		return "Not enough coins"
	end
	owned[id] = true
	Data.push(player, "owned")
	return nil
end

function Store.equip(player: Player, kind: string, id: string): string?
	local profile = Data.get(player)
	if not profile or (kind ~= "trail" and kind ~= "portal" and kind ~= "title") then
		return "Can't wear that"
	elseif id ~= "" and not (profile.owned :: any)[kind][id] then
		return "You don't own that yet"
	end
	(profile.equipped :: any)[kind] = id
	Data.push(player, "equipped")
	Characters.publish(player)
	if kind == "portal" then
		IslandService.rebuild(player)
	end
	return nil
end

function Store.prompt(player: Player, product: string): string?
	local id = Shop.products[product]
	local kind, item = unlock(product)
	local profile = Data.get(player)
	if not id or id == 0 or not kind or not item or not profile then
		return "That isn't for sale right now"
	elseif (profile.owned :: any)[kind][item] then
		return "You already have it"
	end
	MarketplaceService:PromptProductPurchase(player, id)
	return nil
end

-- Roblox calls this until we answer PurchaseGranted, so: grant once, save, and only
-- then say yes. A crash in between means Roblox asks again and the receipt id stops a
-- second grant.
function Store.receipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = if player then Data.get(player) else nil
	if not player or not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(profile.receipts, info.PurchaseId) then
		local name: string? = nil
		for product, id in Shop.products do
			if id == info.ProductId and id ~= 0 then
				name = product
			end
		end
		local kind, item = unlock(name or "")
		if not kind or not item then
			warn(`[Store] Unknown product {info.ProductId}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		(profile.owned :: any)[kind][item] = true
		table.insert(profile.receipts, info.PurchaseId)
		while #profile.receipts > RECEIPTS_KEPT do
			table.remove(profile.receipts, 1)
		end
		Data.push(player, "owned")
		Rewards.toast(player, "Thank you! It's yours now.", "good")
	end
	return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function Store.start()
	MarketplaceService.ProcessReceipt = Store.receipt
end

return Store
