--!strict
-- Trading creatures between two players in the same server.
--
-- How a trade is kept fair and safe:
--   * Clients only ever say "this is my offer" and "I'm ready". The server decides what
--     each offer is worth, whether it is really owned, and when the swap happens.
--   * Any change to either offer clears both Ready marks and locks them for a moment.
--     "Ready" names the version of the table it was pressed for, so a last-second change
--     can never be agreed to by accident.
--   * After both are ready there is a countdown in which either can back out.
--   * The swap itself is decided by one record written once (see Data), so a crash can't
--     copy or lose a creature.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Swap = require(Shared.Lib.Swap)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Characters = require(script.Parent.Characters)
local Islands = require(script.Parent.Islands)
local Analytics = require(script.Parent.Analytics)

local Trades = {}

local ASK_SECONDS = 20
local ASK_AGAIN = 10 -- after a no, wait this long before asking the same player
local LOCK = 2
local COUNTDOWN = 4

type Offer = { Types.CreatureRef }
type Side = { player: Player, offer: Offer, ready: boolean }
type Table = { a: Side, b: Side, rev: number, lockUntil: number, phase: string, countEnds: number }

local tables: { [Player]: Table } = {}
local asks: { [Player]: { [Player]: number } } = {} -- asks[to][from] = when it expires
local refused: { [Player]: { [Player]: number } } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function sides(deal: Table, player: Player): (Side, Side)
	if deal.a.player == player then
		return deal.a, deal.b
	end
	return deal.b, deal.a
end

local function send(deal: Table)
	for _, player in { deal.a.player, deal.b.player } do
		if player.Parent then
			local mine, theirs = sides(deal, player)
			Net.event("Trade"):FireClient(player, {
				open = true,
				with = theirs.player.DisplayName,
				withId = theirs.player.UserId,
				mine = mine.offer,
				theirs = theirs.offer,
				mineReady = mine.ready,
				theirsReady = theirs.ready,
				rev = deal.rev,
				lockUntil = deal.lockUntil,
				phase = deal.phase,
				countEnds = deal.countEnds,
			})
		end
	end
end

local function finish(deal: Table, why: string, done: boolean)
	for _, player in { deal.a.player, deal.b.player } do
		if tables[player] == deal then
			tables[player] = nil
			player:SetAttribute("Trading", nil)
			if player.Parent then
				Net.event("Trade"):FireClient(player, { open = false, why = why, done = done })
			end
		end
	end
end

-- Why this player can't trade right now, or nil if they can.
local function busy(player: Player): string?
	local profile = Data.get(player)
	if not profile or not player.Parent then
		return "They aren't here right now"
	elseif profile.tutorial == 0 then
		return "They're still on their first adventure"
	elseif player:GetAttribute("Rift") ~= nil then
		return "They're inside a rift"
	elseif tables[player] or profile.swap then
		return "They're already trading"
	end
	return nil
end

local function begin(a: Player, b: Player)
	local deal: Table = {
		a = { player = a, offer = {}, ready = false },
		b = { player = b, offer = {}, ready = false },
		rev = 1,
		lockUntil = 0,
		phase = "open",
		countEnds = 0,
	}
	for _, player in { a, b } do
		tables[player] = deal
		player:SetAttribute("Trading", true)
		asks[player] = nil
	end
	send(deal)
end

function Trades.ask(player: Player, userId: number): string?
	local other = Players:GetPlayerByUserId(userId)
	if not other or other == player then
		return "They aren't here right now"
	end
	local mine = busy(player)
	if mine then
		return if player:GetAttribute("Rift") ~= nil then "Escape the rift first" else "Finish what you're doing first"
	end
	local theirs = busy(other)
	if theirs then
		return theirs
	end
	-- They asked us already: that's a yes from both.
	if asks[player] and (asks[player][other] or 0) > now() then
		begin(other, player)
		return nil
	end
	local profile = Data.get(other)
	if profile and not profile.settings.trades then
		return "They've turned trade requests off"
	elseif refused[other] and (refused[other][player] or 0) > now() then
		return "They said not right now"
	end
	asks[other] = asks[other] or {}
	if (asks[other][player] or 0) > now() then
		return "You've already asked. Give them a moment"
	end
	asks[other][player] = now() + ASK_SECONDS
	Net.event("TradeAsked"):FireClient(other, player.UserId, player.DisplayName, ASK_SECONDS)
	Rewards.toast(player, `Asked {other.DisplayName} to trade`, "info")
	return nil
end

function Trades.answer(player: Player, userId: number, yes: boolean): string?
	local other = Players:GetPlayerByUserId(userId)
	local waiting = asks[player]
	if not other or not waiting or (waiting[other] or 0) < now() then
		return "That request has gone"
	end
	waiting[other] = nil
	if not yes then
		refused[player] = refused[player] or {}
		refused[player][other] = now() + ASK_AGAIN
		Rewards.toast(other, `{player.DisplayName} can't trade right now`, "info")
		return nil
	end
	if busy(player) then
		return "Finish what you're doing first"
	end
	local theirs = busy(other)
	if theirs then
		return theirs
	end
	begin(other, player)
	return nil
end

function Trades.offer(player: Player, offer: Offer): string?
	local deal, profile = tables[player], Data.get(player)
	if not deal or not profile then
		return "You're not trading"
	elseif deal.phase == "swapping" then
		return "Too late to change it now"
	elseif not Swap.canGive(profile, offer) then
		return "You can only trade spares"
	end
	local mine, theirs = sides(deal, player)
	mine.offer = offer
	mine.ready, theirs.ready = false, false
	deal.phase = "open"
	deal.rev += 1
	deal.lockUntil = now() + LOCK
	send(deal)
	return nil
end

-- Writes the swap. Yields; both players see "swapping" meanwhile.
local function swap(deal: Table)
	deal.phase = "swapping"
	send(deal)
	local a, b = deal.a.player, deal.b.player
	local pa, pb = Data.get(a), Data.get(b)
	if not pa or not pb or not Swap.canGive(pa, deal.a.offer) or not Swap.canGive(pb, deal.b.offer) then
		finish(deal, "Something changed, so nothing was swapped", false)
		return
	end
	local id = HttpService:GenerateGUID(false)
	local users = { a.UserId, b.UserId }

	-- 1. Mark both saves as being in this trade.
	pa.swap, pb.swap = id, id
	local saved, waiting = true, 2
	for _, player in { a, b } do
		task.spawn(function()
			saved = Data.save(player) and saved
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end

	-- 2. Decide. Whatever gets written here first is what happened.
	local wanted: Data.Deal = if saved then { a = a.UserId, b = b.UserId, giveA = deal.a.offer, giveB = deal.b.offer } else { void = true }
	local answer = Data.decide(id, wanted, users)
	while not answer do
		-- The store is out of reach. Keep asking: the marks hold until there's an answer,
		-- and if everyone leaves, their next join picks it up from the same record.
		if Data.get(a) ~= pa and Data.get(b) ~= pb then
			finish(deal, "", false)
			return
		end
		task.wait(5)
		answer = Data.decide(id, { void = true }, users)
	end
	local result = answer :: Data.Deal

	-- 3. Settle both sides at once, then save.
	local done = not result.void
	for _, player in { a, b } do
		local profile = Data.get(player)
		if profile and profile.swap == id then
			if done then
				Islands.settleJar(player)
			end
			local fresh = Data.settle(player.UserId, profile, result)
			if done then
				Rewards.welcome(player, fresh)
				Characters.publish(player)
				Characters.stats(player)
				Islands.refresh(player)
				Analytics.event(player, "Traded")
			end
		end
	end
	finish(deal, if done then "Traded!" else "The save didn't go through, so nothing was swapped", done)

	local settled, left = true, 2
	for _, player in { a, b } do
		task.spawn(function()
			settled = Data.save(player) and settled
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	if settled then
		Data.forget(id)
	end
end

function Trades.ready(player: Player, ready: boolean, rev: number): string?
	local deal = tables[player]
	if not deal then
		return "You're not trading"
	elseif deal.phase == "swapping" then
		return nil
	end
	local mine, theirs = sides(deal, player)
	if ready then
		if rev ~= deal.rev then
			return "The trade just changed. Take another look"
		elseif now() < deal.lockUntil then
			return "Take a moment to look first"
		elseif #mine.offer + #theirs.offer == 0 then
			return "Put something on the table first"
		end
	end
	mine.ready = ready
	if mine.ready and theirs.ready then
		deal.phase = "count"
		deal.countEnds = now() + COUNTDOWN
		local agreed = deal.rev
		task.delay(COUNTDOWN, function()
			if tables[player] == deal and deal.phase == "count" and deal.rev == agreed and mine.ready and theirs.ready and now() >= deal.countEnds - 0.05 then
				swap(deal)
			end
		end)
	else
		deal.phase = "open"
	end
	send(deal)
	return nil
end

function Trades.cancel(player: Player): string?
	local deal = tables[player]
	if deal then
		if deal.phase == "swapping" then
			return "Too late to change it now"
		end
		finish(deal, `{player.DisplayName} left the trade`, false)
	end
	return nil
end

-- Called when someone leaves the server or enters a rift. Must not yield.
function Trades.leaving(player: Player)
	local deal = tables[player]
	if deal and deal.phase ~= "swapping" then
		finish(deal, `{player.DisplayName} left the trade`, false)
	end
	asks[player] = nil
	refused[player] = nil
	for _, list in { asks, refused } do
		for _, from in list do
			from[player] = nil
		end
	end
end

return Trades
