--!nonstrict
-- What this player has, as the server last told us, and the one way to ask the server for
-- something. Nothing is ever changed here on the client's own account.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local S = { data = nil, touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled }
local listeners = {}

function S.onChange(f) -- f(data), now and after every change
	table.insert(listeners, f)
	if S.data then
		task.spawn(f, S.data)
	end
end
remotes.Sync.OnClientEvent:Connect(function(d)
	S.data = d
	for _, f in listeners do
		task.spawn(f, d)
	end
end)

-- returns ok, result-or-reason. Waits for the server.
function S.ask(action: string, ...): (boolean, any)
	local ran, ok, res = pcall(remotes.Request.InvokeServer, remotes.Request, action, ...)
	if not ran then
		return false, "No connection. Please try again."
	end
	return ok, res
end
function S.get(name: string): number
	return player:GetAttribute(name) or 0
end
function S.watch(names: { string }, f)
	for _, n in names do
		player:GetAttributeChangedSignal(n):Connect(f)
	end
	task.spawn(f)
end

function S.spotOf(uid: string): number?
	for i, u in S.data.spots do
		if u == uid then
			return tonumber(i)
		end
	end
	return nil
end
-- everything in the bag as a list, best ones first
function S.bag()
	local out = {}
	for uid, c in if S.data then S.data.creatures else {} do
		table.insert(out, { uid = uid, id = c.id, info = CreatureConfig[c.id], skin = c.skin, lock = c.lock == true, spot = S.spotOf(uid), n = tonumber(string.sub(uid, 2)) })
	end
	table.sort(out, function(a, b)
		if a.id ~= b.id then
			return a.info.Coins > b.info.Coins or (a.info.Coins == b.info.Coins and a.info.Order < b.info.Order)
		end
		return a.n < b.n
	end)
	return out
end
function S.count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
function S.short(n: number): string
	if n < 10000 then
		local s = tostring(math.floor(n))
		return if n >= 1000 then string.sub(s, 1, -4) .. "," .. string.sub(s, -3) else s
	elseif n < 1e6 then
		return string.format("%.1fK", math.floor(n / 100) / 10)
	elseif n < 1e9 then
		return string.format("%.2fM", math.floor(n / 1e4) / 100)
	end
	return string.format("%.2fB", math.floor(n / 1e7) / 100)
end
_ = EconomyConfig

return S
