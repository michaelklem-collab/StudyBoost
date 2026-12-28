--!strict
-- Decides when something happens. Mostly it decides that nothing does.
--
-- Tension builds while things are calm and is spent on events: small ones often, loud ones
-- rarely and never close together. What's picked is different every time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Lore = require(ReplicatedStorage:WaitForChild("Shared").Config.Lore)
local Progress = require(script.Parent.Parent.Services.Progress)

local Director = {}
Director.__index = Director

type Event = { id: string, weight: number, loud: boolean?, rare: boolean?, from: number, run: (any, any, any) -> boolean? }

local function around(run: any, member: any, low: number, high: number): Vector3
	local a = run.seed:NextNumber() * math.pi * 2
	return (run:position(member) :: Vector3) + Vector3.new(math.cos(a), 0, math.sin(a)) * run.seed:NextNumber(low, high)
end

local function pick(run: any, list: { any }): any
	return if #list > 0 then list[run.seed:NextInteger(1, #list)] else nil
end

-- A room next door, or a few doors off, that nobody is in.
local function empty(run: any, near: number): any
	local options = {}
	for _, room in run.level.order do
		local used = false
		for _, member in run:awake() do
			used = used or member.room == room
		end
		local _, away = run:nearest(room.center)
		if not used and away < near then
			table.insert(options, room)
		end
	end
	return pick(run, options)
end

local events: { Event } = {
	-- Footsteps that aren't yours, and stop when they get to you.
	{
		id = "steps",
		weight = 10,
		from = 1,
		run = function(run, member)
			local root = member.player.Character.HumanoidRootPart
			local start = root.Position - root.CFrame.LookVector * 24
			run:spawn(function()
				for i = 0, 8 do
					local now = run:position(member)
					if not now then
						return
					end
					run:sound("step_tile", start:Lerp(now - root.CFrame.LookVector * 5, i / 8), { volume = 0.7 + i * 0.1, pitch = 0.85 }, member.player)
					task.wait(0.52)
				end
			end)
			return true
		end,
	},
	{
		id = "knock",
		weight = 7,
		from = 1,
		run = function(run, member)
			local at = around(run, member, 8, 14) + Vector3.new(0, 2, 0)
			run:sound("knock", at)
			run:later(3.2, function()
				run:sound("knock", at, { volume = 1.1 })
			end)
			return true
		end,
	},
	{
		id = "doorfar",
		weight = 9,
		from = 1,
		run = function(run)
			local options = {}
			for id, door in run.level.doors do
				if door.kind ~= "open" and door.kind ~= "shutter" and not door.locked and not door.sealed and not run:anyoneSees(door.at + Vector3.new(0, 4, 0)) then
					local _, away = run:nearest(door.at)
					if away > 14 and away < 80 then
						table.insert(options, id)
					end
				end
			end
			local id = pick(run, options)
			if not id then
				return false
			end
			run:swing(id, not run.level.doors[id].open)
			return true
		end,
	},
	{
		id = "lampdie",
		weight = 8,
		from = 1,
		run = function(run, member)
			local lamp = member.room and pick(run, run:lampsIn(member.room.id))
			if not lamp or lamp.held then
				return false
			end
			local before = lamp.model:GetAttribute("Mode")
			lamp.held = before
			lamp.model:SetAttribute("Mode", "dying")
			run:sound("light_buzz", lamp.at, { length = 3 })
			run:later(3.2, function()
				lamp.model:SetAttribute("Mode", "off")
				run:sound("light_die", lamp.at)
				task.wait(9)
				lamp.model:SetAttribute("Mode", before)
				lamp.held = nil
			end)
			return true
		end,
	},
	-- Three seconds of nothing, and when it comes back the furniture has been thinking.
	{
		id = "blackout",
		weight = 6,
		from = 1,
		run = function(run, member, self)
			if not member.room or #run:lampsIn(member.room.id) == 0 then
				return false
			end
			run:sound("power_down", run:position(member), { volume = 0.6 })
			run:dim(member.room.id, 3)
			run:later(1.2, function()
				self:shift(member.room.id)
			end)
			return true
		end,
	},
	{
		id = "whisper",
		weight = 7,
		from = 2,
		run = function(run, member)
			run:sound("whisper", around(run, member, 2.5, 4) + Vector3.new(0, 2, 0), { volume = 0.8 }, member.player)
			return true
		end,
	},
	{
		id = "radio",
		weight = 6,
		from = 1,
		run = function(run, member)
			run:sound("radio_burst", nil, { volume = 0.7 }, member.player)
			run:say("RADIO", pick(run, { "- do not follow -", "- can hear this -", "- forty-one, forty-one, forty-t-", "- is anybody still up there -", "- the lights, do not -" }), 2.6, member.player)
			return true
		end,
	},
	{
		id = "phone",
		weight = 5,
		from = 1,
		run = function(run)
			local room = empty(run, 70)
			if not room then
				return false
			end
			run:spawn(function()
				for _ = 1, 2 do
					run:sound("phone", room.center + Vector3.new(0, 3, 0))
					task.wait(6.4)
				end
			end)
			return true
		end,
	},
	{
		id = "shift",
		weight = 9,
		from = 1,
		run = function(_run, _member, self)
			return self:shift(nil)
		end,
	},
	{
		id = "scrawl",
		weight = 7,
		from = 2,
		run = function(run, _member, self)
			return self:scrawl(pick(run, Lore.scrawls))
		end,
	},
	{
		id = "giggle",
		weight = 4,
		from = 2,
		run = function(run)
			local room = empty(run, 90)
			if not room then
				return false
			end
			run:sound("giggle", room.center + Vector3.new(0, 3, 0), { pitch = 0.92 })
			return true
		end,
	},
	{
		id = "groan",
		weight = 8,
		from = 1,
		run = function(run, member)
			run:sound(if run.seed:NextNumber() < 0.6 then "groan" else "bang", around(run, member, 30, 60) + Vector3.new(0, 10, 0))
			return true
		end,
	},
	{
		id = "torch",
		weight = 6,
		from = 2,
		run = function(run, member)
			if not member.torch then
				return false
			end
			run:scare("torch", { seconds = 2.2 }, member.player)
			return true
		end,
	},
	-- One too many of you, for a little while.
	{
		id = "extra",
		weight = 4,
		from = 2,
		run = function(run)
			run:tell("Scare", "extra", { seconds = 14, crew = run:size() + 1 })
			return true
		end,
	},
	{
		id = "drag",
		weight = 5,
		from = 2,
		run = function(run, member)
			run:sound("drag", around(run, member, 14, 24) + Vector3.new(0, 12, 0), { pitch = 0.8 })
			return true
		end,
	},
	{
		id = "chime",
		weight = 2,
		from = 1,
		run = function(run, member)
			run:sound("chime", around(run, member, 40, 60), { volume = 0.7 })
			return true
		end,
	},
	-- Somebody crosses a doorway.
	{
		id = "cross",
		weight = 6,
		from = 1,
		run = function(run, member)
			local at = run:position(member) :: Vector3
			local options = {}
			for _, spot in run.level.spots.watch or {} do
				local away = (spot.at.Position - at).Magnitude
				if away > 24 and away < 70 and run:sees(member, spot.at.Position + Vector3.new(0, 6, 0)) then
					table.insert(options, spot.at)
				end
			end
			local spot = pick(run, options)
			if not spot then
				return false
			end
			run:scare("cross", { kind = "watcher", at = spot }, member.player)
			return true
		end,
	},
	-- The loud ones.
	{
		id = "slam",
		weight = 5,
		loud = true,
		from = 1,
		run = function(run, member)
			for id, door in run.level.doors do
				if door.open and door.kind ~= "open" and door.kind ~= "shutter" and not door.sealed then
					local away = (door.at - (run:position(member) :: Vector3)).Magnitude
					if away > 5 and away < 26 then
						run:swing(id, false, true)
						run:sound("door_slam", door.at + Vector3.new(0, 4, 0))
						run:scare("shake", { power = 0.7 }, member.player)
						return true
					end
				end
			end
			return false
		end,
	},
	{
		id = "bangnear",
		weight = 5,
		loud = true,
		from = 2,
		run = function(run, member)
			run:sound("bang_near", around(run, member, 4, 7) + Vector3.new(0, 3, 0), { volume = 1.2 })
			run:scare("shake", { power = 0.6 }, member.player)
			return true
		end,
	},
	{
		id = "faceflash",
		weight = 3,
		loud = true,
		from = 3,
		run = function(run, member)
			if not member.room then
				return false
			end
			run:dim(member.room.id, 0.9)
			run:later(0.5, function()
				run:scare("glimpse", { kind = pick(run, { "watcher", "silent" }) }, member.player)
			end)
			return true
		end,
	},
	-- Somebody is stood right behind you, and waits for you to notice.
	{
		id = "behind",
		weight = 6,
		loud = true,
		from = 1,
		run = function(run, member)
			run:scare("behind", { kind = pick(run, if run.chapter < 3 then { "watcher", "staff" } else { "watcher", "silent", "staff" }) }, member.player)
			return true
		end,
	},
	-- Overhead.
	{
		id = "ceiling",
		weight = 5,
		loud = true,
		from = 2,
		run = function(run, member)
			if not member.room or member.room.open then
				return false
			end
			run:scare("ceiling", nil, member.player)
			return true
		end,
	},
	-- The lights go out one at a time, towards you.
	{
		id = "lampwalk",
		weight = 5,
		loud = true,
		from = 1,
		run = function(run, member)
			local at = run:position(member) :: Vector3
			local lamps: { any } = {}
			for _, lamp in if member.room then run:lampsIn(member.room.id) else {} do
				if not lamp.held then
					table.insert(lamps, lamp)
				end
			end
			if #lamps < 3 then
				return false
			end
			table.sort(lamps, function(a: any, b: any)
				return (a.at - at).Magnitude > (b.at - at).Magnitude
			end)
			for i, lamp: any in lamps do
				lamp.held = lamp.model:GetAttribute("Mode")
				-- The last one takes its time.
				run:later(i * 0.6 + (if i == #lamps then 1.5 else 0), function()
					lamp.model:SetAttribute("Mode", "off")
					run:sound("light_die", lamp.at, { volume = 0.6 + i / #lamps * 0.6 })
					if i == #lamps then
						run:sound("breath_close", (run:position(member) or at) + Vector3.new(0, 2, 0), nil, member.player)
						if run.chapter >= 2 then
							run:scare("glimpse", { kind = "watcher" }, member.player)
						end
					end
					task.wait(5 + i * 0.3)
					if lamp.model:GetAttribute("Mode") == "off" then
						lamp.model:SetAttribute("Mode", lamp.held)
					end
					lamp.held = nil
				end)
			end
			return true
		end,
	},
	-- Leaning out from the edge of a doorway.
	{
		id = "peek",
		weight = 8,
		from = 1,
		run = function(run, member)
			local options = {}
			for _, door in run.level.doors do
				local away = (door.at - (run:position(member) :: Vector3)).Magnitude
				if door.open and door.kind ~= "shutter" and away > 16 and away < 48 and run:sees(member, door.at + Vector3.new(0, 5, 0)) then
					table.insert(options, door)
				end
			end
			local door = pick(run, options)
			if not door then
				return false
			end
			run:scare("peek", { at = door.face, width = door.width }, member.player)
			return true
		end,
	},
	{
		id = "breath",
		weight = 6,
		from = 1,
		run = function(run, member)
			local root = member.player.Character.HumanoidRootPart
			run:sound("breath_close", (root.CFrame * CFrame.new(0.8, 1.8, 2)).Position, nil, member.player)
			return true
		end,
	},
	{
		id = "growl",
		weight = 5,
		from = 2,
		run = function(run, member)
			run:sound("growl", around(run, member, 22, 36), { pitch = 0.8 })
			return true
		end,
	},
	{
		id = "scrape",
		weight = 6,
		from = 1,
		run = function(run, member)
			-- Metal along the other side of the wall, going the same way as you.
			local side = around(run, member, 9, 12) - (run:position(member) :: Vector3)
			run:spawn(function()
				for _ = 1, 3 do
					local now = run:position(member)
					if not now then
						return
					end
					run:sound("scrape", now + side, nil, member.player)
					task.wait(1.5)
				end
			end)
			return true
		end,
	},
	-- Things that hardly ever happen.
	{
		id = "audience",
		weight = 0.5,
		rare = true,
		from = 1,
		run = function(run, member)
			-- Every chair in the room is facing you.
			local n = 0
			for _, item in run.level.loose do
				if member.room and item.room == member.room.id and (item.kind == "chair" or item.kind == "swivel") then
					local at = item.model:GetPivot().Position
					local to = run:position(member) :: Vector3
					item.model:PivotTo(CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z)))
					n += 1
				end
			end
			return n >= 2
		end,
	},
	{
		id = "gathering",
		weight = 0.5,
		rare = true,
		from = 3,
		run = function(run, member)
			if not member.room or member.room.w * member.room.d < 200 then
				return false
			end
			-- All of them, for as long as it takes to see them.
			run:sound("power_down", run:position(member), { volume = 0.6 })
			run:dim(member.room.id, 2.6)
			run:later(0.8, function()
				run:scare("gathering", { center = member.room.center, w = member.room.w, d = member.room.d }, member.player)
			end)
			return true
		end,
	},
	{
		id = "yourname",
		weight = 0.6,
		rare = true,
		from = 2,
		run = function(_run, member, self)
			return self:scrawl(string.lower(member.player.DisplayName) .. " was here")
		end,
	},
	{
		id = "yourself",
		weight = 0.5,
		rare = true,
		from = 3,
		run = function(run, member)
			for _, spot in run.level.spots.watch or {} do
				local head = spot.at.Position + Vector3.new(0, 5, 0)
				local away = (spot.at.Position - (run:position(member) :: Vector3)).Magnitude
				if away > 26 and away < 60 and run:sees(member, head) then
					run:scare("cross", { kind = "friend", at = spot.at, face = member.player.UserId, still = 1.6 }, member.player)
					return true
				end
			end
			return false
		end,
	},
}
Director.events = events

function Director.new(run: any): any
	return setmetatable({ run = run, tension = 0, last = os.clock(), loudAt = os.clock() + 45, quietUntil = os.clock() + 14, recent = {}, met = {}, on = true, seen = 0 }, Director)
end

-- After something bad, let them breathe.
function Director.calm(self: any, seconds: number)
	self.quietUntil = math.max(self.quietUntil, os.clock() + seconds)
	self.tension = 0
end

-- The first good look at each of them is worth remembering.
function Director.witnessed(self: any, kind: string)
	if not self.met[kind] then
		self.met[kind] = true
		for _, player in self.run:players() do
			Progress.stat(player, "met_" .. kind, 1)
		end
	end
end

-- Moves things in a room while nobody is looking at it.
function Director.shift(self: any, only: string?): boolean
	local run = self.run
	local options = {}
	for _, item in run.level.loose do
		local at = item.model:GetPivot().Position
		if (not only or item.room == only) and (only or not run:anyoneSees(at + Vector3.new(0, 2, 0))) then
			local _, away = run:nearest(at)
			if away < 90 and away > 5 then
				table.insert(options, item)
			end
		end
	end
	if #options == 0 then
		return false
	end
	for _ = 1, math.min(#options, run.seed:NextInteger(1, 3)) do
		local item: any = table.remove(options, run.seed:NextInteger(1, #options))
		local roll = run.seed:NextNumber()
		local home = item.home
		if roll < 0.45 then
			item.model:PivotTo(home * CFrame.Angles(0, math.pi, 0)) -- turned to face the wall
		elseif roll < 0.8 then
			item.model:PivotTo(home * CFrame.Angles(0, run.seed:NextNumber(-1.2, 1.2), 0))
		else
			item.model:PivotTo(home * CFrame.new(0, 0.9, -0.6) * CFrame.Angles(-math.pi / 2, 0, 0)) -- on its back
		end
	end
	return true
end

-- Words on a wall nobody can see, for somebody to find.
function Director.scrawl(self: any, words: string): boolean
	local run = self.run
	local options = {}
	for _, blank in run.level.blanks do
		local room = run.level.rooms[blank.room]
		local along = blank.at - (if blank.side == "n" or blank.side == "s" then room.x else room.z)
		local at = run.level:onWall(blank.room, blank.side, along, 6, 0.12)
		if not blank.used and not room.open and not run:anyoneSees(at.Position) then
			local _, away = run:nearest(at.Position)
			if away < 80 then
				table.insert(options, { blank = blank, at = at })
			end
		end
	end
	local spot = pick(run, options)
	if not spot then
		return false
	end
	spot.blank.used = true
	run.level:text(
		run.level.model,
		spot.at,
		math.min(9, spot.blank.width - 1),
		3,
		words,
		{ font = Enum.Font.IndieFlower, size = 58, color = Color3.fromRGB(26, 20, 18), tilt = run.seed:NextNumber(-6, 6), fade = 0.12 }
	)
	return true
end

-- The safest you ever feel is while you're reading.
function Director.reading(self: any, member: any)
	local run = self.run
	if self.on and os.clock() > self.loudAt and os.clock() > self.quietUntil and run.seed:NextNumber() < 0.22 then
		self.loudAt = os.clock() + run.seed:NextNumber(60, 110)
		run:scare("behind", { kind = "watcher", wait = true }, member.player)
	end
end

function Director.fire(self: any, event: Event, member: any): boolean
	local ok, done = pcall(event.run, self.run, member, self)
	if not ok then
		warn(`[Director] {event.id}: {done}`)
		return false
	end
	if done then
		self.last = os.clock()
		self.recent[event.id] = os.clock()
		self.seen += 1
		if event.loud then
			self.loudAt = os.clock() + self.run.seed:NextNumber(55, 105)
		end
		if event.rare then
			Progress.award(member.player, "rare")
		end
	end
	return done == true
end

function Director.step(self: any, dt: number)
	local run = self.run
	local now = os.clock()
	if not self.on or now < self.quietUntil then
		return
	end
	self.tension += dt
	-- Somewhere between nine and twenty-five seconds, and you never know which.
	if self.tension < (self.gap or 14) then
		return
	end
	self.tension = 0
	self.gap = run.seed:NextNumber(9, 25) * (if run.challenges.nightmare then 0.8 else 1)
	local awake = run:awake()
	local member = pick(run, awake)
	if not member or now < member.safeUntil then
		return
	end
	if member.hidden then
		-- Lockers are safe. They needn't feel it.
		if now > (self.slatsAt or 0) and run.seed:NextNumber() < 0.45 then
			self.slatsAt = now + 90
			run:scare("slats", { kind = pick(run, { "watcher", "silent" }) }, member.player)
		end
		return
	end
	for _ = 1, 4 do
		local total, options = 0, {}
		for _, event in events do
			local ago = now - (self.recent[event.id] or -1000)
			if event.from <= run.chapter and ago > (if event.rare then 600 else 50) and (not event.loud or now > self.loudAt) then
				total += event.weight
				table.insert(options, event)
			end
		end
		local roll = run.seed:NextNumber() * total
		for _, event in options do
			roll -= event.weight
			if roll <= 0 then
				if self:fire(event, member) then
					return
				end
				break
			end
		end
	end
end

Director.Workspace = Workspace

return Director
