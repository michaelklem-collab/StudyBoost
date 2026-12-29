--!nonstrict
-- What this game sells for Robux. Roblox gives every product a number that differs from game
-- to game, so nobody has to copy numbers around: when a server starts it asks Roblox for the
-- game's developer products and recognises them by name (Shop.ITEMS). The numbers found are
-- attributes under ReplicatedStorage.ShopIds, where the shop window reads them.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shop = require(ReplicatedStorage.Shared.Defs.Shop)
local T = {}
T.ready = false -- the first search is over
T.searching = false

local folder = Instance.new("Folder")
folder.Name = "ShopIds"
folder.Parent = ReplicatedStorage
local ids = {} -- [key] = product
local sold = {} -- [product] = key; keeps every number ever seen, for receipts that arrive late

local function plain(s): string
	return (string.gsub(string.lower(tostring(s)), "[^%w]", ""))
end

function T.id(key: string): number
	return ids[key] or 0
end
function T.pass(key: string): number
	for _, item in Shop.ITEMS do
		if item.key == key then
			return item.pass
		end
	end
	return 0
end
function T.sold(product: number): string?
	return sold[product]
end

local function set(item, id: number)
	ids[item.key] = id
	sold[id] = item.key
	folder:SetAttribute(item.key, id)
end

-- The list Roblox returns carries more than one number per product, and only one of them can be
-- bought. The right one is the one whose own page has the same name.
local function buyable(entry, name: string): number?
	for _, field in { "ProductId", "DeveloperProductId", "productId", "developerProductId", "id" } do
		local id = tonumber(entry[field])
		if id and id > 0 then
			local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Product)
			if ok and type(info) == "table" and plain(info.Name) == name and info.IsForSale ~= false then
				return id
			end
		end
	end
	return nil
end

-- Looks for products that are still missing. Returns how many items can be bought now.
function T.search(): number
	if T.searching then
		return 0
	end
	T.searching = true
	local wanted, missing = {}, 0
	for _, item in Shop.ITEMS do
		if item.product > 0 then
			set(item, item.product)
		elseif item.pass <= 0 and not ids[item.key] then
			wanted[plain(item.name)] = item
			missing += 1
		end
	end
	if missing > 0 and game.GameId ~= 0 then
		local ok, pages = pcall(MarketplaceService.GetDeveloperProductsAsync, MarketplaceService)
		while ok and pages do
			for _, entry in pages:GetCurrentPage() do
				local name = plain(entry.Name or entry.name or entry.displayName or "")
				local item = wanted[name]
				local id = item and not ids[item.key] and buyable(entry, name)
				if id then
					set(item, id)
				end
			end
			if pages.IsFinished then
				break
			end
			ok = pcall(pages.AdvanceToNextPageAsync, pages)
		end
		if not ok then
			warn("Robux shop: Roblox did not list this game's products; the shop tries again later.")
		end
	end
	local n = 0
	for _, item in Shop.ITEMS do
		if ids[item.key] or item.pass > 0 then
			n += 1
		end
	end
	folder:SetAttribute("Ready", n)
	folder:SetAttribute("Total", #Shop.ITEMS)
	T.searching, T.ready = false, true
	return n
end

function T.start()
	for _, item in Shop.ITEMS do
		if item.pass > 0 then
			folder:SetAttribute(item.key .. "Pass", item.pass)
		end
	end
	task.spawn(function()
		-- a new product shows up without restarting the servers
		while T.search() < #Shop.ITEMS do
			task.wait(180)
		end
	end)
end

return T
