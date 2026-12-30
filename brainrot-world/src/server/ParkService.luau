--!nonstrict
-- Which park belongs to whom, and what everybody can see standing in it. The creatures
-- themselves are drawn by the clients from the attributes set here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local W = require(Config.WorldConfig)
local CreatureConfig = require(Config.CreatureConfig)
local Data = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)
local P = {}
local plots = {} -- [index] = {model, owner}
P.plots = plots

function P.of(player)
	for i, p in plots do
		if p.owner == player then
			return i, p
		end
	end
	return nil
end

local GREY = Color3.fromRGB(176, 178, 196)
local function paint(i: number)
	local p = plots[i]
	local owner = p.owner
	local d = owner and Data.data(owner)
	p.model:SetAttribute("Owner", if owner then owner.UserId else nil)
	p.model.NameSign.SurfaceGui.TextLabel.Text = if owner then string.upper(string.sub(owner.DisplayName, 1, 14)) .. "'S PARK" else "FREE PARK"
	local label = p.model.NameSign.SurfaceGui.TextLabel
	label.TextSize = 100 * math.min(1, 12.5 / #label.Text) -- long names fit too
	p.model.Bank.Collect.Enabled = owner ~= nil
	for k = 1, #W.SPOTS do
		local uid = d and d.spots[tostring(k)]
		local c = uid and d.creatures[uid]
		p.spots[k]:SetAttribute("Skin", if c then c.skin else nil)
		p.spots[k]:SetAttribute("Creature", if c then c.id else nil)
		p.pads[k].Color = if d and k <= d.slots then p.tint else GREY
	end
end

-- how many coins a second this document's park makes
function P.income(d): number
	local n = 0
	for _, uid in d.spots do
		local c = d.creatures[uid]
		if c then
			n += CreatureConfig[c.id].Coins
		end
	end
	return n
end

local function claim(player)
	if P.of(player) then
		return
	end
	for i, p in plots do
		if not p.owner then
			p.owner = player
			player:SetAttribute("Plot", i)
			paint(i)
			return
		end
	end
	warn("no free park for " .. player.Name .. ": set the server size to " .. #plots)
end

local PLACES = {
	Hub = function()
		return W.SPAWN
	end,
	Lab = function()
		return W.LAB_STAND
	end,
	Meadow = function()
		return W.WORLDS.Meadow.SPAWN
	end,
	Candy = function(player)
		if (player:GetAttribute("Level") or 1) < W.WORLDS.Candy.Level then
			return nil, "Candy Catastrophe opens at level " .. W.WORLDS.Candy.Level .. "."
		end
		return W.WORLDS.Candy.SPAWN
	end,
	Catwalk = function() -- in the first row
		return CFrame.new(0, 4, 34)
	end,
	Pond = function()
		return CFrame.new(W.WORLDS.Meadow.PIER_AT + Vector3.new(0, 2, W.WORLDS.Meadow.PIER.long + 8))
	end,
	Arena = function() -- in front of the fountain, where events happen
		return CFrame.new(0, 4, 40) * CFrame.Angles(0, math.pi, 0)
	end,
	Park = function(player)
		local i = P.of(player)
		return i and W.PLOTS[i] * W.GATE
	end,
}
local function travel(player, where: string)
	local f = PLACES[where]
	local to, why
	if f then
		to, why = f(player)
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not to then
		return false, why or "There is no such place."
	end
	if not (hum and hum.Health > 0 and char.PrimaryPart) then
		return false, "One moment."
	end
	pcall(function()
		player:RequestStreamAroundAsync(to.Position, 2)
	end)
	if not char.Parent then
		return false, "One moment."
	end
	char:PivotTo(to * CFrame.new((math.random() - 0.5) * 6, 0, (math.random() - 0.5) * 4))
	return true
end

function P.start()
	for i = 1, W.MAX_PLAYERS do
		local m = workspace.PlayerPlots["Plot" .. i]
		local p = { model = m, spots = {}, pads = {}, owner = nil, tint = m.Pad1.Color }
		for k = 1, #W.SPOTS do
			p.spots[k], p.pads[k] = m["Spot" .. k], m["Pad" .. k]
		end
		plots[i] = p
		paint(i)
	end
	Players.PlayerAdded:Connect(claim)
	for _, p in Players:GetPlayers() do
		claim(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local i, p = P.of(player)
		if i and p then
			p.owner = nil
			paint(i)
		end
	end)
	local function refresh(player)
		local i = P.of(player)
		if i then
			paint(i)
		end
	end
	table.insert(Data.onReady, refresh)
	table.insert(Data.onChange, refresh)
	Security.on("Travel", { "id" }, travel, 0.5, 3)
end

return P
