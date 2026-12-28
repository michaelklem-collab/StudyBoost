--!strict
-- Robux. Everything is bought once and kept, nothing is random, and nothing sold changes
-- how a chapter plays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pranks = require(Shared.Config.Pranks)
local Data = require(script.Parent.Data)

local Store = {}

local RECEIPTS_KEPT = 100

local function ownsAll(profile: any, gifts: { string }): boolean
	for _, id in gifts do
		if not profile.owned[id] then
			return false
		end
	end
	return true
end

local function deliver(player: Player, profile: any, product: string): boolean
	local gifts = Pranks.gives(product)
	for _, id in gifts do
		profile.owned[id] = true
		if Pranks.guns[id] and profile.gun == "" then
			profile.gun = id
		end
	end
	Data.push(player, "owned", "gun")
	return #gifts > 0
end

-- Returns whether the purchase window (or, in Studio, the thing itself) is on its way.
function Store.buy(player: Player, product: any): (boolean, string?)
	local profile = Data.get(player)
	local id = if type(product) == "string" then Pranks.products[product] else nil
	if not profile or not id then
		return false, "That isn't for sale."
	elseif ownsAll(profile, Pranks.gives(product)) then
		return false, "You already have it."
	elseif id == 0 then
		if RunService:IsStudio() then
			-- Not on Roblox yet: free in Studio, so everything can be tried.
			deliver(player, profile, product)
			return true, nil
		end
		return false, "That isn't on sale yet."
	end
	MarketplaceService:PromptProductPurchase(player, id)
	return true, nil
end

-- Roblox asks until we say PurchaseGranted, so: hand it over once, save, and only then
-- say yes. If the server dies in between it asks again, and the receipt stops a second one.
function Store.receipt(info: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile: any = if player then Data.get(player) else nil
	if not player or not profile then
		return later
	end
	if not table.find(profile.receipts, info.PurchaseId) then
		local name: string? = nil
		for product, id in Pranks.products do
			if id == info.ProductId and id ~= 0 then
				name = product
			end
		end
		if not name or not deliver(player, profile, name) then
			warn(`[Store] Unknown product {info.ProductId}`)
			return later
		end
		table.insert(profile.receipts, info.PurchaseId)
		while #profile.receipts > RECEIPTS_KEPT do
			table.remove(profile.receipts, 1)
		end
		Net.event("Toast"):FireClient(player, "bought")
	end
	return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else later
end

local function read(item: any, names: { string }): any
	for _, name in names do
		if item[name] ~= nil then
			return item[name]
		end
	end
	return nil
end

-- Finds our products by their names on the Creator Dashboard, so no ids need copying.
function Store.link()
	local wanted: { [string]: string } = {}
	for _, entry in Pranks.listing do
		if Pranks.products[entry.product] == 0 then
			wanted[string.lower(entry.name)] = entry.product
		end
	end
	local ok, problem = pcall(function()
		local pages = MarketplaceService:GetDeveloperProductsAsync()
		while true do
			for _, item in pages:GetCurrentPage() :: { any } do
				local id = tonumber(read(item, { "ProductId", "productId", "DeveloperProductId", "Id", "id" }))
				local name = read(item, { "Name", "name", "DisplayName", "displayName" })
				local product = if type(name) == "string" then wanted[string.lower(name)] else nil
				if id and product then
					Pranks.products[product] = id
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
	-- Clients read these to know what can be bought.
	for product, id in Pranks.products do
		ReplicatedStorage:SetAttribute(`Product_{product}`, id)
	end
end

function Store.start()
	MarketplaceService.ProcessReceipt = Store.receipt
	task.spawn(Store.link)
end

return Store
