--!strict
-- Cosmetics: bought with coins, or with Robux through Developer Products.
-- No random items, and nothing that changes how a run plays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shop = require(Shared.Config.Shop)
local Islands = require(Shared.Config.Islands)
local Vehicles = require(Shared.Config.Vehicles)
local VehicleService = require(script.Parent.Vehicles)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Characters = require(script.Parent.Characters)
local IslandService = require(script.Parent.Islands)

local Store = {}

local RECEIPTS_KEPT = 100
local WEARABLE = { trail = true, portal = true, title = true, hat = true, aura = true, paint = true, skin = true, vehicle = true }

-- Everything a product name unlocks. Empty for a one-off show or an unknown name.
local function unlock(product: string): { Shop.Gift }
	for _, pack in Shop.packs do
		if pack.product == product then
			return pack.gives
		end
	end
	for _, cosmetic in Shop.cosmetics do
		if cosmetic.product == product then
			return { { kind = cosmetic.kind, id = cosmetic.id } }
		end
	end
	for _, theme in Islands.themes do
		if theme.product == product then
			return { { kind = "theme", id = theme.id } }
		end
	end
	return {}
end

local function ownsAll(profile: Types.Profile, gifts: { Shop.Gift }): boolean
	for _, gift in gifts do
		if not (profile.owned :: any)[gift.kind][gift.id] then
			return false
		end
	end
	return true
end

-- Hands over what a product name stands for.
local function deliver(player: Player, profile: Types.Profile, product: string): boolean
	local show = Shop.shows[product]
	if show then
		Net.event("Show"):FireAllClients(product, player.DisplayName, show.seconds)
		return true
	end
	local gifts = unlock(product)
	for _, gift in gifts do
		(profile.owned :: any)[gift.kind][gift.id] = true
	end
	Data.push(player, "owned")
	return #gifts > 0
end

function Store.buyWithCoins(player: Player, id: string): string?
	local profile, cosmetic, vehicle = Data.get(player), Shop.byId[id], Vehicles.byId[id]
	local price = if cosmetic then cosmetic.coins elseif vehicle then vehicle.coins else 0
	if not profile or price <= 0 then
		return "That can't be bought with coins"
	end
	local owned: { [string]: boolean } = (profile.owned :: any)[if cosmetic then cosmetic.kind else "vehicle"]
	if owned[id] then
		return "You already have it"
	elseif not Rewards.pay(player, price, 0, if cosmetic then "Cosmetic" else "Vehicle") then
		return "Not enough coins"
	end
	owned[id] = true
	Data.push(player, "owned")
	return nil
end

function Store.equip(player: Player, kind: string, id: string): string?
	local profile = Data.get(player)
	if not profile or not WEARABLE[kind] then
		return "Can't wear that"
	elseif id ~= "" and not (profile.owned :: any)[kind][id] then
		return "You don't own that yet"
	elseif id == "" and (kind == "paint" or kind == "vehicle") then
		return "Pick another one instead"
	end
	(profile.equipped :: any)[kind] = id
	Data.push(player, "equipped")
	Characters.publish(player)
	if kind == "portal" then
		IslandService.rebuild(player)
	elseif kind == "paint" or kind == "skin" then
		VehicleService.dress(player)
	end
	return nil
end

function Store.prompt(player: Player, product: string): string?
	local id = Shop.products[product]
	local gifts = unlock(product)
	local profile = Data.get(player)
	if not id or not profile or (#gifts == 0 and not Shop.shows[product]) then
		return "That isn't for sale right now"
	elseif #gifts > 0 and ownsAll(profile, gifts) then
		return "You already have it"
	elseif id == 0 then
		if RunService:IsStudio() then
			-- No price set yet: free in Studio, so everything can be tried.
			deliver(player, profile, product)
			return nil
		end
		return "That isn't for sale right now"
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
		if not name or not deliver(player, profile, name) then
			warn(`[Store] Unknown product {info.ProductId}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(profile.receipts, info.PurchaseId)
		while #profile.receipts > RECEIPTS_KEPT do
			table.remove(profile.receipts, 1)
		end
		Rewards.toast(player, if Shop.shows[name] then "Thank you! Look up!" else "Thank you! It's yours now.", "good")
	end
	return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Finds the ids of our products by their names on the Creator Dashboard, so nothing has
-- to be copied by hand. An id written in Config/Shop still wins.
local function readField(item: any, names: { string }): any
	for _, name in names do
		if item[name] ~= nil then
			return item[name]
		end
	end
	return nil
end

function Store.link()
	local wanted: { [string]: string } = {}
	for _, entry in Shop.listing do
		if Shop.products[entry.product] == 0 then
			wanted[string.lower(entry.name)] = entry.product
		end
	end
	local ok, problem = pcall(function()
		local pages = MarketplaceService:GetDeveloperProductsAsync()
		while true do
			for _, item in pages:GetCurrentPage() :: { any } do
				local id = tonumber(readField(item, { "ProductId", "productId", "DeveloperProductId", "Id", "id" }))
				local name = readField(item, { "Name", "name", "DisplayName", "displayName" })
				local product = if type(name) == "string" then wanted[string.lower(name)] else nil
				if id and product then
					Shop.products[product] = id
				end
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	if not ok and not RunService:IsStudio() then
		warn(`[Store] Couldn't read the product list: {problem}`)
	end
	-- Clients read these to know what is for sale.
	for product, id in Shop.products do
		ReplicatedStorage:SetAttribute(`Product_{product}`, id)
	end
end

function Store.start()
	MarketplaceService.ProcessReceipt = Store.receipt
	task.spawn(Store.link)
end

return Store
