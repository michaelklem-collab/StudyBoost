--!nonstrict
-- Buying looks with Robux. A purchase is granted when Roblox says so and only then counted as done
-- when it has been saved. Products are found by their name, so no numbers have to be typed in.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ShopData = require(game:GetService("ReplicatedStorage").Shared.ShopData)
local Save = require(script.Parent.SaveManager)
local G = require(script.Parent.Game)
local P = { byId = {}, id = {} }

local function plain(s): string
	return (string.gsub(string.lower(tostring(s)), "[^%w]", ""))
end
-- the list carries several numbers per product; the one whose own page has the same name is for sale
local function buyable(entry, name: string): (number?, number?)
	for _, field in { "ProductId", "DeveloperProductId", "productId", "developerProductId", "id" } do
		local id = tonumber(entry[field])
		if id and id > 0 then
			local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Product)
			if ok and type(info) == "table" and plain(info.Name) == name and info.IsForSale ~= false then
				return id, info.PriceInRobux
			end
		end
	end
	return nil, nil
end
function P.find()
	if game.GameId == 0 then
		return
	end
	local names = {}
	for _, i in ShopData.ITEMS do
		if i.robux then
			names[plain(ShopData.product(i))] = i.id
		end
	end
	local ok, err = pcall(function()
		local pages = MarketplaceService:GetDeveloperProductsAsync()
		while true do
			for _, q in pages:GetCurrentPage() do
				local name = plain(q.Name or q.name or q.displayName or "")
				local id = names[name]
				if id and not P.id[id] then
					local num, price = buyable(q, name)
					if num then
						P.byId[num], P.id[id] = id, num
						G.session:SetAttribute("Price_" .. id, price or ShopData.ITEM[id].robux)
					end
				end
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	if not ok then
		warn("shop: " .. tostring(err))
	end
end
function P.buy(player, id)
	local i, d = ShopData.ITEM[id], Save.data(player)
	if not i or not i.robux or not d or ShopData.owns(i, d, player.Name) then
		return false, "You already have this."
	end
	if not P.id[id] then
		return false, "This is not on sale yet."
	end
	MarketplaceService:PromptProductPurchase(player, P.id[id])
	return true
end
function P.wear(player, id)
	local i, d = ShopData.ITEM[id], Save.data(player)
	if not i or not i.slot or not d or not ShopData.owns(i, d, player.Name) then
		return false, "You do not have this yet."
	end
	Save.change(player, function(q)
		q.wear[i.slot] = id
	end)
	return true
end
function P.receipt(r)
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player, id = Players:GetPlayerByUserId(r.PlayerId), P.byId[r.ProductId]
	local d = player and Save.data(player)
	if not d or not id or Save.live[player].temp then
		return later
	end
	if not table.find(d.receipts, r.PurchaseId) then
		Save.change(player, function(q)
			q.owned[id] = true
			table.insert(q.receipts, r.PurchaseId)
			if #q.receipts > 40 then
				table.remove(q.receipts, 1)
			end
			local slot = ShopData.ITEM[id].slot
			if slot then
				q.wear[slot] = id
			end
		end)
		G.tell(player, "toast", "Thank you. " .. ShopData.ITEM[id].name .. " is yours.")
	end
	return if Save.saveNow(player) then Enum.ProductPurchaseDecision.PurchaseGranted else later
end
function P.start()
	MarketplaceService.ProcessReceipt = P.receipt
	task.spawn(P.find)
end
return P
