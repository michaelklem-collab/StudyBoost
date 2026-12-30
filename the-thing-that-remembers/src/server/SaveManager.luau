--!nonstrict
-- One document per player: chapter, documents, endings, settings, looks. A server claims a document
-- while its owner is there, and nothing is ever written that was not read first.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Lore = require(Shared.Story.Lore)
local ShopData = require(Shared.ShopData)
local G = require(script.Parent.Game)
local S = { live = {} }
local STORE = "TheThingThatRemembers_v1"
local TTL = 100
local session = if game.JobId and game.JobId ~= "" then game.JobId else "studio-" .. math.random(1, 1e9)
local live = S.live
local store
local function getStore()
	if not store then
		local ok, s = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
		store = ok and s or nil
	end
	return store
end
local function key(p)
	return "p_" .. p.UserId
end
S.PREFS = { subtitles = true, voices = true, camera = true, reduced = false, music = 0.8, sound = 1, voice = 1, sens = 0.5, torch = 0.8, text = 1 }
function S.fresh()
	return { v = 1, chapter = 0, step = 1, seed = 0, best = 0, docs = {}, endings = {}, side = {}, owned = {}, wear = table.clone(ShopData.DEFAULT), receipts = {}, prefs = table.clone(S.PREFS), stats = { taken = 0, secs = 0, runs = 0 } }
end
local function int(n, lo, hi)
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), lo, hi) else lo
end
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = copy(x)
	end
	return o
end
function S.clean(raw)
	local d = S.fresh()
	raw = if type(raw) == "table" then raw else {}
	local function tab(k)
		return if type(raw[k]) == "table" then raw[k] else {}
	end
	d.chapter, d.best = int(raw.chapter, 0, 12), int(raw.best, 0, 12)
	d.step, d.seed = int(raw.step, 1, 20), int(raw.seed, 0, 1e6)
	for id in tab("docs") do
		if Lore.DOC[id] then
			d.docs[id] = true
		end
	end
	for _, e in { "escape", "replacement", "truth", "forgotten" } do
		if tab("endings")[e] == true then
			d.endings[e] = true
		end
	end
	for k in tab("side") do
		if type(k) == "string" and #k < 30 then
			d.side[k] = true
		end
	end
	for id in tab("owned") do
		if ShopData.ITEM[id] then
			d.owned[id] = true
		end
	end
	for slot, id in tab("wear") do
		local i = ShopData.ITEM[id]
		if i and i.slot == slot then
			d.wear[slot] = id
		end
	end
	for i, r in tab("receipts") do
		if type(r) == "string" and type(i) == "number" then
			table.insert(d.receipts, r)
		end
	end
	for k, v in S.PREFS do
		d.prefs[k] = S.pref(k, tab("prefs")[k])
		_ = v
	end
	for k in d.stats do
		d.stats[k] = int(tab("stats")[k], 0, 1e9)
	end
	return d
end
function S.pref(k, v)
	local std = S.PREFS[k]
	if type(std) == "boolean" then
		return if type(v) == "boolean" then v else std
	elseif type(std) == "number" then
		return if type(v) == "number" and v == v then math.clamp(v, 0, if k == "text" then 2 else 1) else std
	end
	return nil
end
function S.data(p)
	local s = live[p]
	return s and s.data
end
function S.push(p)
	local s = live[p]
	if s and s.data then
		G.tell(p, "profile", s.data, s.temp == true)
		p:SetAttribute("Jacket", s.data.wear.jacket)
		p:SetAttribute("Torch", s.data.wear.torch)
		p:SetAttribute("Badge", s.data.wear.badge)
	end
end
function S.change(p, f)
	local s = live[p]
	if s and s.data then
		f(s.data)
		s.dirty = true
		S.push(p)
		return true
	end
	return false
end

local function load(p, s)
	local st = getStore()
	for try = 1, 13 do
		if not st then
			break
		end
		local taken = false
		local ok, doc = pcall(function()
			return st:UpdateAsync(key(p), function(old)
				old = if type(old) == "table" then old else {}
				local l = old.lock
				if type(l) == "table" and l.id ~= session and os.time() - (l.at or 0) < TTL then
					taken = true
					return nil
				end
				taken = false
				old.lock = { id = session, at = os.time() }
				return old
			end)
		end)
		if ok and not taken then
			s.data = S.clean(type(doc) == "table" and doc.data)
			break
		elseif not ok and (string.find(tostring(doc), "403") or string.find(tostring(doc), "publish") or string.find(tostring(doc), "Studio")) then
			break -- saving is not allowed here at all: no use in letting the player wait
		elseif try >= 5 and not taken or live[p] ~= s then
			break
		end
		task.wait(math.min(2 ^ try / 2, 10))
	end
	if not s.data then
		s.data, s.temp = S.fresh(), true
		if live[p] == s then
			warn("no saved data for " .. p.Name .. "; this visit is not saved")
		end
	end
	if live[p] ~= s then -- gone while it was loading
		S.save(p, s, true)
		return
	end
	S.push(p)
end
function S.save(p, s, leaving)
	local st = getStore()
	if not st or not s.data or s.temp or s.lost then
		return false
	end
	while s.saving do
		task.wait(0.1)
	end
	s.saving = true
	local good = false
	for try = 1, 5 do
		local lost = false
		s.dirty = false
		local ok = pcall(function()
			st:UpdateAsync(key(p), function(old)
				old = if type(old) == "table" then old else {}
				if type(old.lock) == "table" and old.lock.id ~= session then
					lost = true
					return nil
				end
				lost = false
				old.data = copy(s.data)
				old.lock = if leaving then nil else { id = session, at = os.time() }
				return old
			end)
		end)
		if lost then
			s.lost = true
			break
		elseif ok then
			good = true
			break
		end
		s.dirty = true
		task.wait(try / 2)
	end
	s.saving = false
	return good
end
function S.saveNow(p): boolean -- true once it is really written
	local s = live[p]
	return s ~= nil and S.save(p, s)
end
local leaving = 0
function S.add(p)
	if not live[p] then
		local s = {}
		live[p] = s
		load(p, s)
	end
end
function S.remove(p)
	local s = live[p]
	if s then
		live[p] = nil
		leaving += 1
		pcall(S.save, p, s, true)
		leaving -= 1
	end
end
function S.start()
	task.spawn(function()
		while true do
			task.wait(50)
			for p, s in table.clone(live) do
				task.spawn(S.save, p, s)
			end
		end
	end)
	game:BindToClose(function()
		for p in table.clone(live) do
			task.spawn(S.remove, p)
		end
		local t0 = os.clock()
		while leaving > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)
	_ = Players
end
return S
