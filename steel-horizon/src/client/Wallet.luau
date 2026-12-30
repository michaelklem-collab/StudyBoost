--!nonstrict
-- The player's own copy of their progress. The server decides everything; this only displays.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Defs = require(Shared.Defs.Vehicles)
local Shop = require(Shared.Defs.Shop)
local Gear = require(Shared.Defs.Gear)
local Progress = require(Shared.Defs.Progress)
local W = { credits = 0, ready = false, temp = false, vip = false, arsenal = false, free = false, version = 0 } :: any
local shop = ReplicatedStorage:WaitForChild("ShopIds") -- which products the server has found (Store)
local owned, tokens, gear = {}, {}, {}
W.ROBUX = utf8.char(0xE002) -- the Robux sign in Roblox fonts

function W.set(p)
	W.credits, W.ready, W.temp, W.vip, W.arsenal, W.free = p.credits, p.ready, p.temp, p.vip, p.arsenal, p.free == true
	owned, tokens = {}, p.tokens or {}
	for _, id in p.owned do
		owned[id] = true
	end
	W.xp, W.loadout, W.up, W.stats, W.arms, W.prefs = p.xp or 0, p.loadout, p.up or {}, p.stats or {}, p.arms or {}, p.prefs
	W.style = p.style
	W.career = p.career or { feats = {}, login = { 0, 0 } }
	gear = {}
	for _, key in p.gear or {} do
		gear[key] = true
	end
	W.version += 1
end
W.xp, W.up, W.stats, W.arms = 0, {}, {}, {}
W.career = { feats = {}, login = { 0, 0 } } :: any
W.loadout = nil :: any
-- an item of the armoury: reached by level, bought, or part of the style pack
function W.has(key: string): boolean
	local it = Gear.ITEMS[key]
	return it ~= nil and (W.free or it.price == 0 or gear[key] == true or (it.level ~= nil and it.level <= (Progress.at(W.xp))) or (W.style == true and Gear.STYLE[it.kind] == true) or (it.feat ~= nil and ((W.career.feats or {})[it.feat[1]] or 0) >= it.feat[2]))
end
-- steps of an upgrade of one vehicle: "armour", "engine", "gun"
function W.steps(id: string): { [string]: number }
	return Gear.steps(W.up[id])
end
function W.owns(id: string): boolean
	local d = Defs[id]
	return (d ~= nil and Shop.STARTER[id] == true) or W.free or W.arsenal or owned[id] == true
end
function W.token(d): boolean
	return d.class ~= "infantry" and (tokens[tostring(d.tier)] or 0) > 0
end
-- the strongest machine of a class this player can take out right now
function W.best(class: string): string
	local best, first
	if class == "infantry" then
		return "Custom"
	end
	for _, id in if class == "infantry" then Defs.KITS else Defs.ORDER do
		if Defs[id].class == class then
			first = first or id
			if W.owns(id) and (not best or Defs[id].tier > Defs[best].tier) then
				best = id
			end
		end
	end
	return best or first
end

-- 12345 -> 12,345
function W.comma(n: number): string
	local s = tostring(math.floor(n))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

-- the price Roblox really charges, once it is known; until then the one written in Shop.luau
local prices = {}
local function price(product: number, guess: number, pass: boolean?): number
	if product > 0 and prices[product] == nil then
		prices[product] = guess
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, product, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
			if ok and info and info.PriceInRobux then
				prices[product] = info.PriceInRobux
				W.version += 1
			end
		end)
	end
	return prices[product] or guess
end
-- what an item of Shop.ITEMS costs in Robux, and whether it can be bought at all
function W.robux(key: string, guess: number): (number, boolean)
	local id, pass = shop:GetAttribute(key) or 0, shop:GetAttribute(key .. "Pass") or 0
	if id > 0 then
		return price(id, guess), true
	elseif pass > 0 then
		return price(pass, guess, true), true
	end
	return guess, false
end
shop.AttributeChanged:Connect(function()
	W.version += 1
end)
return W
