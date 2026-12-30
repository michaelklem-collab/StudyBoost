--!nonstrict
-- THE THING THAT REMEMBERS, server. Everything that counts is decided here.
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local G = require(script.Game)
local Save = require(script.SaveManager)
local Shop = require(script.Shop)
local Inventory = require(script.InventoryManager)
local Chapters = require(script.ChapterManager)
local Party = require(script.MultiplayerManager)
local Monster = require(script.MonsterAI)
local Director = require(script.HorrorDirector)

local ASK = {}
function ASK.play(p, chapter)
	return Party.play(p, chapter, false)
end
function ASK.continue(p)
	return Party.play(p, nil, true)
end
function ASK.join(p)
	return Party.join(p)
end
function ASK.leave(p)
	Party.leave(p)
	return true
end
function ASK.alone(p) -- a server of one's own
	if game.PrivateServerId ~= "" then
		return false, "You are already alone here."
	end
	local ok = pcall(function()
		local o = Instance.new("TeleportOptions")
		o.ReservedServerId = HttpService:GenerateGUID(false)
		TeleportService:TeleportAsync(game.PlaceId, { p }, o)
	end)
	return ok, if ok then "Taking you somewhere quiet." else "That did not work. You can also play here."
end
function ASK.skip(p)
	if G.phase == "cut" and G.skips then
		G.skips[p] = true
	end
	return true
end
function ASK.pause(p, on) -- the world waits only for somebody who is alone
	local s = G.who[p]
	if s then
		s.paused = on == true
		G.paused = #G.players() == 1 and s.phase == "play" and s.paused
	end
	return true
end
function ASK.code(p, id, digits)
	return type(id) == "string" and Chapters.code(p, id, digits)
end
function ASK.puzzle(p, id, a, b)
	if type(id) ~= "string" then
		return false
	end
	return Chapters.puzzle(p, id, a, b)
end
function ASK.mark(p, id)
	return type(id) == "string" and Chapters.mark(p, id)
end
function ASK.voice(p, id, open)
	return type(id) == "string" and Chapters.voice(p, id, open == true)
end
function ASK.battery(p)
	return Inventory.reload(p)
end
function ASK.unhide(p)
	local s = G.who[p]
	if s and s.hidden and not s.taken and G.phase == "play" then
		G.hide(p, nil)
	end
	return true
end
function ASK.stuck(p) -- back to the last safe place
	local s = G.who[p]
	if s and s.phase == "play" and G.phase == "play" and G.W and not s.taken and Monster.state ~= "Hunting" then
		G.hide(p, nil)
		G.place(p, G.spawn)
		return true
	end
	return false
end
function ASK.prefs(p, t)
	if type(t) ~= "table" then
		return false
	end
	return Save.change(p, function(d)
		for k in Save.PREFS do
			if t[k] ~= nil then
				d.prefs[k] = Save.pref(k, t[k])
			end
		end
	end)
end
function ASK.buy(p, id)
	return Shop.buy(p, id)
end
function ASK.wear(p, id)
	local ok, why = Shop.wear(p, id)
	if ok then
		Party.dress(p)
	end
	return ok, why
end
function ASK.hello(p)
	Save.push(p)
	return Save.data(p) ~= nil
end

local calls = {}
G.remotes.Ask.OnServerInvoke = function(p, what, ...)
	local f = type(what) == "string" and ASK[what]
	if not f or not G.who[p] then
		return false
	end
	local c = calls[p] or { t = os.clock(), n = 0 } -- at most 20 a second
	calls[p] = c
	if os.clock() - c.t > 1 then
		c.t, c.n = os.clock(), 0
	end
	c.n += 1
	if c.n > 20 then
		return false
	end
	return f(p, ...)
end
G.remotes.Look.OnServerEvent:Connect(function(p, ...)
	Party.look(p, ...)
end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, p)
	local id = prompt:GetAttribute("Thing")
	if id and G.W and prompt:IsDescendantOf(G.W.model) then
		Chapters.touch(p, id)
	end
end)
game:GetService("Players").PlayerRemoving:Connect(function(p)
	calls[p] = nil
end)
Shop.start()
Save.start()
Party.start()

local slow = 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.25)
	Monster.tick(dt)
	slow += dt
	if slow >= 0.2 then
		Party.tick(slow)
		Chapters.tick()
		Director.tick(slow)
		slow = 0
	end
end)

