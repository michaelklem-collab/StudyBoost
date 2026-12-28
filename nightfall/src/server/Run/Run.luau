--!strict
-- One crew going down. Owns the level, the people in it, what they've done, and whatever
-- else is in there with them. Everything that matters is decided here; clients are only
-- told what they'd see and hear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Lore = require(Shared.Config.Lore)
local Chapters = require(Shared.Config.Chapters)
local Looks = require(script.Parent.Parent.World.Looks)
local Services = script.Parent.Parent.Services
local Bodies = require(Services.Bodies)
local Progress = require(Services.Progress)
local Data = require(Services.Data)
local Nav = require(script.Parent.Nav)
local Director = require(script.Parent.Director)
local Monsters = script.Parent.Monsters
local Places = script.Parent.Parent.Chapters

local Run = {}
Run.__index = Run

local kinds: { [string]: any } = {
	watcher = require(Monsters.Watcher),
	crawler = require(Monsters.Crawler),
	mimic = require(Monsters.Mimic),
	silent = require(Monsters.Silent),
	friend = require(Monsters.Friend),
}

export type Member = {
	player: Player,
	out: boolean, -- taken, and not back yet
	safeUntil: number,
	hidden: string?,
	noise: number,
	pace: number,
	last: Vector3?,
	room: any,
	takes: number,
	ran: boolean,
	whole: boolean, -- here from the start of the chapter
	torch: boolean,
	pitch: number,
	drift: number,
	sure: Vector3?,
}

local STEP = 0.1
local GRACE = 8

function Run.new(slot: number, origin: Vector3, challenges: { [string]: boolean }): any
	local folder = Instance.new("Folder")
	folder.Name = `Run{slot}`
	folder.Parent = Workspace
	return setmetatable({
		slot = slot,
		origin = origin,
		folder = folder,
		challenges = challenges,
		members = {} :: { [Player]: Member },
		level = nil :: any,
		chapter = 0,
		monsters = {} :: { any },
		threads = {} :: { thread },
		used = {} :: { [string]: number },
		usedBy = {} :: { [string]: Player },
		items = {} :: { string },
		flags = {} :: { [string]: any }, -- kept from chapter to chapter
		result = nil :: any,
		objective = nil :: any,
		over = false,
		checkpoint = CFrame.new(origin),
		takes = 0,
		mercy = 0,
		startedAt = 0,
		seed = Random.new(),
		ended = nil :: any,
		moved = nil :: any,
	}, Run)
end

-- Who is here --------------------------------------------------------------------------------

function Run.players(self: any): { Player }
	local list = {}
	for player in self.members do
		table.insert(list, player)
	end
	table.sort(list, function(a: any, b: any)
		return a.UserId < b.UserId
	end)
	return list
end

function Run.size(self: any): number
	return #self:players()
end

function Run.tell(self: any, name: string, ...: any)
	local remote = Net.event(name)
	for player in self.members do
		remote:FireClient(player, ...)
	end
end

function Run.position(_self: any, member: Member): Vector3?
	local root = Bodies.root(member.player)
	return if root then root.Position else nil
end

-- People who can be frightened right now.
function Run.awake(self: any): { Member }
	local list = {}
	for _, member in self.members do
		if not member.out and self:position(member) then
			table.insert(list, member)
		end
	end
	table.sort(list, function(a: any, b: any)
		return a.player.UserId < b.player.UserId
	end)
	return list
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Run.nearest(self: any, at: Vector3, fair: boolean?): (Member?, number)
	local best: Member?, least = nil, math.huge
	for _, member in self:awake() do
		if not fair or os.clock() > member.safeUntil then
			local d = flat((self:position(member) :: Vector3) - at).Magnitude
			if d < least then
				best, least = member, d
			end
		end
	end
	return best, least
end

function Run.add(self: any, player: Player)
	if self.members[player] or self.over then
		return
	end
	local member: Member = {
		player = player,
		out = false,
		safeUntil = os.clock() + GRACE,
		hidden = nil,
		noise = 0,
		pace = 0,
		last = nil,
		room = nil,
		takes = 0,
		ran = false,
		whole = false,
		torch = player:GetAttribute("Torch") == true,
		pitch = 0,
		drift = 0,
		sure = nil,
	}
	self.members[player] = member
	player:SetAttribute("Run", self.slot)
	if self.level then
		self:brief(player)
		task.spawn(Bodies.teleport, player, self:seat(player))
	end
end

function Run.remove(self: any, player: Player)
	if not self.members[player] then
		return
	end
	self:unhide(player)
	self.members[player] = nil
	player:SetAttribute("Run", nil)
	Net.event("Run"):FireClient(player, { phase = "gone" })
	if self:size() == 0 then
		self:stop()
	end
end

-- A place by the checkpoint, so nobody stands in anybody.
function Run.seat(self: any, player: Player): CFrame
	local at = table.find(self:players(), player) or 1
	return self.checkpoint * CFrame.new((at - 1) % 2 * 3 - 1.5, 0, (at - 1) // 2 * 3)
end

function Run.brief(self: any, player: Player)
	local info = Chapters.of(self.chapter)
	Net.event("Run"):FireClient(player, {
		phase = "start",
		chapter = self.chapter,
		name = info.name,
		line = info.line,
		slot = self.slot,
		origin = self.origin,
		bed = self.level.bed,
		challenges = self.challenges,
		startedAt = self.startedAt,
		crew = self:size(),
		feeds = self.level.feeds,
		era = self.level.era,
	})
	if self.objective then
		Net.event("Objective"):FireClient(player, self.objective.text, self.objective.hint, self.items)
	end
end

-- Telling them things ----------------------------------------------------------------------------

function Run.goal(self: any, text: string, hint: string?)
	self.objective = { text = text, hint = hint }
	self:tell("Objective", text, hint, self.items)
end

function Run.say(self: any, who: string, text: string, seconds: number?, to: Player?)
	local long = seconds or math.clamp(1.6 + #text * 0.055, 2, 9)
	if to then
		Net.event("Say"):FireClient(to, who, text, long)
	else
		self:tell("Say", who, text, long)
	end
end

function Run.sound(self: any, name: string, at: Vector3?, extra: any?, to: Player?)
	if to then
		Net.event("Sound"):FireClient(to, name, at, extra)
	else
		self:tell("Sound", name, at, extra)
	end
end

function Run.scare(self: any, kind: string, data: any?, to: Player?)
	if to then
		Net.event("Scare"):FireClient(to, kind, data)
	else
		self:tell("Scare", kind, data)
	end
	self.director.last = os.clock()
end

-- Anything loud enough to be heard by something that listens.
function Run.noise(self: any, at: Vector3, reach: number, player: Player?)
	for _, monster in self.monsters do
		local hear: any = monster.hear
		if hear ~= nil then
			local _ = (hear :: any)(monster, at, reach, player)
		end
	end
end

-- Things the story waits for ------------------------------------------------------------------

function Run.wait(self: any, seconds: number)
	task.wait(if self.challenges.speedrun then math.min(seconds, 0.6) else seconds)
end

function Run.waitUse(self: any, id: string): Player
	assert(self.level.uses[id], `Nothing called {id} to use`)
	while not self.used[id] do
		task.wait(STEP)
	end
	return self.usedBy[id]
end

-- Waits for `count` of them (all, if not given). `each` hears about every new one.
function Run.waitMany(self: any, ids: { string }, count: number?, each: ((number, string) -> ())?)
	local seen: { [string]: boolean }, n = {}, 0
	while n < (count or #ids) do
		for _, id in ids do
			if self.used[id] and not seen[id] then
				seen[id] = true
				n += 1
				if each then
					each(n, id)
				end
			end
		end
		task.wait(STEP)
	end
end

function Run.waitRoom(self: any, id: string): Member
	while true do
		for _, member in self:awake() do
			if member.room and member.room.id == id then
				return member
			end
		end
		task.wait(STEP)
	end
end

function Run.waitFor(_self: any, test: () -> any): any
	while true do
		local value = test()
		if value then
			return value
		end
		task.wait(STEP)
	end
end

function Run.spawn(self: any, fn: (...any) -> (), ...: any): thread
	local thread = task.spawn(fn, ...)
	table.insert(self.threads, thread)
	return thread
end

function Run.later(self: any, seconds: number, fn: () -> ())
	self:spawn(function()
		task.wait(seconds)
		fn()
	end)
end

-- Listen for something being used, for as long as this chapter lasts.
function Run.on(self: any, id: string, fn: (Player) -> ())
	assert(self.level.uses[id], `Nothing called {id} to use`)
	self.handlers[id] = fn
end

function Run.offer(self: any, id: string, on: boolean, words: string?)
	local use = self.level.uses[id]
	assert(use, `Nothing called {id} to use`)
	use.prompt.Enabled = on
	if words then
		use.prompt.ActionText = words
	end
end

function Run.give(self: any, item: string)
	if not table.find(self.items, item) then
		table.insert(self.items, item)
		self:tell("Objective", self.objective and self.objective.text, self.objective and self.objective.hint, self.items)
	end
end

function Run.has(self: any, item: string): boolean
	return table.find(self.items, item) ~= nil
end

function Run.spend(self: any, item: string): boolean
	local at = table.find(self.items, item)
	if at then
		table.remove(self.items, at)
		self:tell("Objective", self.objective and self.objective.text, self.objective and self.objective.hint, self.items)
	end
	return at ~= nil
end

function Run.save(self: any, room: string, x: number, z: number, turn: number?)
	self.checkpoint = self.level:at(room, x, z, turn) * CFrame.new(0, 3, 0)
end

-- Something usable that wasn't there when the place was built.
function Run.addUse(self: any, id: string, at: CFrame, words: string, extra: any?): any
	local use = self.level:use(id, at, words, extra)
	use.prompt.Triggered:Connect(function(player: Player)
		self:use(id, player)
	end)
	return use
end

function Run.dropUse(self: any, id: string)
	local use = self.level.uses[id]
	if use then
		self.level.uses[id] = nil
		self.handlers[id] = nil
		use.anchor:Destroy()
	end
end

-- A code lock: `useId` is the pad, and the right digits open `door`.
function Run.keypad(self: any, useId: string, door: string, code: string, title: string)
	self:on(useId, function(player)
		self:open(player, "keypad", { id = door, digits = #code, title = title })
	end)
	self:ask(door, function(player, given)
		local at = self.level.uses[useId].anchor.Position
		if given == code then
			self:sound("right", at)
			self:offer(useId, false)
			self:unlock(door, true)
			return true
		end
		self:sound("wrong", at)
		self:noise(at, 30, player)
		return false
	end)
end

function Run.bed(self: any, name: string)
	self.level.bed = name
	self:tell("Scare", "bed", { bed = name })
end

-- Lets go of the last chapter's story, so nothing can happen during the credits.
function Run.settle(self: any)
	for _, thread in self.threads do
		pcall(task.cancel, thread)
	end
	self.threads = {}
	for _, monster in self.monsters do
		monster:destroy()
	end
	self.monsters = {}
	for player, member in self.members do
		member.safeUntil = math.huge
		self:unhide(player)
	end
end

-- Doors and lights ----------------------------------------------------------------------------

function Run.swing(self: any, id: string, open: boolean, quiet: boolean?)
	local door = self.level.doors[id]
	if door.kind == "open" or door.open == open then
		return
	end
	door.open = open
	door.model:SetAttribute("Open", open)
	for _, leaf in door.leaves do
		for _, p in leaf:GetChildren() do
			if p:IsA("BasePart") and (p:GetAttribute("Solid") or p.CanCollide) then
				p:SetAttribute("Solid", true)
				p.CanCollide = not open
				p.CanQuery = not open
			end
		end
	end
	local use = self.level.uses["door:" .. id]
	if use then
		use.prompt.ActionText = if open then "Close" else "Open"
	end
	if not quiet then
		local steel = door.kind ~= "wood" and door.kind ~= "office"
		self:sound(
			if door.kind == "shutter" then "shutter" elseif not open then "door_shut" elseif steel then "door_steel" else "door_wood",
			door.at + Vector3.new(0, 4, 0),
			if open then nil else { volume = 0.6 }
		)
		self:noise(door.at, if open then 26 else 34)
	end
end

function Run.unlock(self: any, id: string, open: boolean?)
	local door = self.level.doors[id]
	door.locked = false
	if open then
		self:swing(id, true)
	end
end

function Run.lock(self: any, id: string, label: string?)
	local door = self.level.doors[id]
	self:swing(id, false)
	door.locked = true
	door.label = label or door.label
end

-- Which doors lead to rooms people have been in but aren't looking at.
function Run.power(self: any, zone: string, mode: string)
	for _, lamp in self.level.lamps do
		if lamp.zone == zone then
			lamp.model:SetAttribute("Mode", if mode == "first" then lamp.first else mode)
		end
	end
end

function Run.lampsIn(self: any, room: string): { any }
	local list = {}
	for _, lamp in self.level.lamps do
		if lamp.room == room and lamp.model:GetAttribute("Mode") ~= "off" and lamp.model:GetAttribute("Mode") ~= "dead" then
			table.insert(list, lamp)
		end
	end
	return list
end

-- Puts a room's lights out for a while.
function Run.dim(self: any, room: string, seconds: number)
	local lamps = self:lampsIn(room)
	for _, lamp in lamps do
		if not lamp.held then
			lamp.held = lamp.model:GetAttribute("Mode")
			lamp.model:SetAttribute("Mode", "off")
			self:later(seconds, function()
				if lamp.held and lamp.model:GetAttribute("Mode") == "off" then
					lamp.model:SetAttribute("Mode", lamp.held)
				end
				lamp.held = nil
			end)
		end
	end
end

-- Seeing ----------------------------------------------------------------------------------------

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include

function Run.clear(self: any, from: Vector3, to: Vector3): boolean
	rays.FilterDescendantsInstances = { self.level.model }
	return Workspace:Raycast(from, to - from, rays) == nil
end

-- Whether this member could have `at` on screen. First person, so the body faces the view.
function Run.sees(self: any, member: Member, at: Vector3, reach: number?): boolean
	local root = Bodies.root(member.player)
	if not root or member.out or member.hidden then
		return false
	end
	local eye = root.Position + Vector3.new(0, 2, 0)
	local way = at - eye
	if way.Magnitude > (reach or 110) then
		return false
	end
	local flat = Vector3.new(way.X, 0, way.Z)
	if flat.Magnitude > 2 and root.CFrame.LookVector:Dot(flat.Unit) < 0.62 then
		return false
	end
	return self:clear(eye, at)
end

function Run.anyoneSees(self: any, at: Vector3, reach: number?): Member?
	for _, member in self:awake() do
		if self:sees(member, at, reach) then
			return member
		end
	end
	return nil
end

function Run.lit(self: any, at: Vector3): boolean
	for _, lamp in self.level.lamps do
		local mode = lamp.model:GetAttribute("Mode")
		if (mode == "on" or mode == "flicker") and (lamp.at - at).Magnitude < 20 then
			return true
		end
	end
	return false
end

-- The two versions of one night. Furniture marked for one isn't there in the other.
function Run.turn(self: any, era: string)
	self.level.era = era
	for _, item in self.level.model:GetDescendants() do
		local mine = item:IsA("Model") and item:GetAttribute("Era")
		if mine then
			for _, p: any in item:GetDescendants() do
				if p:IsA("BasePart") and (p.CanCollide or p:GetAttribute("Solid")) then
					p:SetAttribute("Solid", true)
					p.CanCollide = mine == era
					p.CanQuery = mine == era
				elseif (p :: any).ClassName == "ProximityPrompt" then
					local prompt: any = p
					prompt.Enabled = mine == era and not self.used[prompt.Name]
				end
			end
		end
	end
	self:tell("Scare", "era", { era = era })
end

-- Hiding ----------------------------------------------------------------------------------------

function Run.hide(self: any, player: Player, id: string)
	local member = self.members[player]
	local place = self.level.hides[id]
	if not member or member.hidden or member.out or place.taken then
		return
	end
	local root = Bodies.root(player)
	if not root then
		return
	end
	place.taken = player
	member.hidden = id
	place.use.prompt.Enabled = false
	root.Anchored = true
	Bodies.place(player, place.at)
	self:sound("locker", place.at.Position)
	Net.event("Hidden"):FireClient(player, place.at)
	for _, monster in self.monsters do
		local saw: any = monster.saw
		if saw ~= nil then
			local _ = (saw :: any)(monster, member, id)
		end
	end
end

function Run.unhide(self: any, player: Player)
	local member = self.members[player]
	if not member or not member.hidden then
		return
	end
	local place = self.level.hides[member.hidden]
	member.hidden = nil
	if place then
		place.taken = nil
		place.use.prompt.Enabled = true
		local root = Bodies.root(player)
		if root then
			Bodies.place(player, place.out)
			root.Anchored = false
		end
		self:sound("locker", place.at.Position)
	end
	Net.event("Hidden"):FireClient(player, nil)
end

-- Being taken -------------------------------------------------------------------------------------

-- Something got them. They wake where the crew last felt safe.
function Run.take(self: any, member: Member, kind: string)
	local player = member.player
	if member.out or self.result or os.clock() < member.safeUntil then
		return
	end
	self:unhide(player)
	member.out = true
	member.takes += 1
	self.takes += 1
	self.mercy = math.min(4, self.mercy + 1)
	Progress.stat(player, "taken", 1)
	local root = Bodies.root(player)
	if root then
		root.Anchored = true
	end
	Net.event("Taken"):FireClient(player, kind)
	for other in self.members do
		if other ~= player then
			self:sound("far_scream", if root then root.Position else nil, { volume = 1.4 }, other)
			Net.event("Toast"):FireClient(other, "taken", player.DisplayName)
		end
	end
	self.director:calm(40)
	self:spawn(function()
		task.wait(3.4)
		if self.challenges.nightmare and self.takes >= 3 then
			self.result = { next = "again" }
			return
		end
		if self.members[player] == member then
			Bodies.teleport(player, self:seat(player), true)
			member.last = nil
			member.out = false
			member.safeUntil = os.clock() + GRACE + self.mercy * 2
			Net.event("Taken"):FireClient(player, nil)
		end
	end)
end

function Run.monster(self: any, kind: string, options: any?): any
	local monster = kinds[kind].new(self, options or {})
	table.insert(self.monsters, monster)
	return monster
end

function Run.banish(self: any, monster: any)
	local at = table.find(self.monsters, monster)
	if at then
		table.remove(self.monsters, at)
	end
	monster:destroy()
end

-- The clock ----------------------------------------------------------------------------------------

function Run.watch(self: any, dt: number)
	local now = os.clock()
	for _, member in self.members do
		local root = Bodies.root(member.player)
		if not root or member.out then
			member.last = nil
			member.noise, member.pace = 0, 0
			continue
		end
		local at = root.Position
		if at.Y < self.origin.Y - 30 then
			Bodies.place(member.player, self:seat(member.player))
			member.last = nil
			continue
		end
		local last = member.last
		member.last = at
		member.room = self.level:roomAt(at) or member.room
		if not last or now - (Bodies.moved[member.player] or 0) < 1 then
			continue
		end
		local speed = flat(at - last).Magnitude / dt
		member.pace += (speed - member.pace) * 0.6
		-- Fifteen is a run. Much more than that, for a while, isn't anybody running.
		member.drift = math.clamp(member.drift + (speed - 24) * dt, 0, 60)
		if member.drift == 0 then
			member.sure = at
		elseif member.drift > 22 then
			-- Back to the last place they got to on foot.
			member.drift = 0
			Bodies.place(member.player, CFrame.new(member.sure or last))
			member.last = nil
			continue
		end
		if member.hidden then
			member.noise = 0
			continue
		end
		if member.pace > 12.5 then
			member.ran = true
		end
		-- How loud their feet are, 0 to 1. Water gives everyone away.
		local wet = member.room ~= nil and Looks[member.room.look].step == "water"
		member.noise = if member.pace < 1 then 0 elseif member.pace < 6.2 then (if wet then 0.25 else 0.06) elseif member.pace < 12 then (if wet then 0.6 else 0.32) else 1
		if member.noise > 0.2 then
			self:noise(at, member.noise * 42 * dt * 4, member.player)
		end
	end
end

function Run.use(self: any, id: string, player: Player)
	local use = self.level and self.level.uses[id]
	local member = self.members[player]
	if not use or not member or member.out or member.hidden or self.result or not use.prompt.Enabled then
		return
	end
	local at = self:position(member)
	if not at or (at - use.anchor.Position).Magnitude > use.prompt.MaxActivationDistance + 5 then
		return
	end
	if string.sub(id, 1, 5) == "door:" then
		self:tryDoor(string.sub(id, 6), player)
		return
	elseif self.level.hides[id] then
		self:hide(player, id)
		return
	elseif string.sub(id, 1, 3) == "ev:" then
		local evidence = string.sub(id, 4)
		if Lore.byId[evidence].kind == "mark" and (member.torch or self:lit(use.anchor.Position)) then
			self:say("", "There's something on the wall here. You can't make it out in this light.", 3, player)
			return
		end
		self:sound(if Lore.byId[evidence].kind == "tape" then "tape_on" else "paper", use.anchor.Position)
		Progress.evidence(player, evidence)
		self.director:reading(member)
		self.flags["ev:" .. evidence] = true
		return
	end
	self.used[id] = (self.used[id] or 0) + 1
	self.usedBy[id] = player
	if use.once then
		use.prompt.Enabled = false
	end
	local handler: any = self.handlers[id]
	if handler ~= nil then
		local _ = (handler :: any)(player)
	end
end

function Run.tryDoor(self: any, id: string, player: Player)
	local door = self.level.doors[id]
	if door.locked then
		local key = door.key
		if key and self:has(key) then
			door.locked = false
			self:say("", `You use the {string.lower(key)}.`, 2.5, player)
			self:sound("switch", door.at)
			self:swing(id, true)
			return
		end
		self:sound("door_locked", door.at + Vector3.new(0, 3.5, 0))
		self:say("", door.label or "Locked.", 2.6, player)
		self:noise(door.at, 20, player)
		return
	end
	if door.busy and os.clock() < door.busy then
		return
	end
	door.busy = os.clock() + 0.5
	self:swing(id, not door.open)
end

-- Clients answer keypads, dials and votes; the chapter that asked checks them.
function Run.answer(self: any, player: Player, id: string, value: any): any
	local check: any = self.questions[id]
	if check == nil or not self.members[player] or self.members[player].out or self.result then
		return false
	end
	return (check :: any)(player, value)
end

function Run.ask(self: any, id: string, check: (Player, any) -> any)
	self.questions[id] = check
end

function Run.open(_self: any, player: Player, kind: string, data: any?)
	Net.event("Open"):FireClient(player, kind, data)
end

-- Chapters -----------------------------------------------------------------------------------------

function Run.clean(self: any)
	self:settle()
	if self.level then
		-- Hold on to everybody while the floor is taken away.
		for player in self.members do
			local root = Bodies.root(player)
			if root then
				root.Anchored = true
			end
		end
		self.level.model:Destroy()
		self.level = nil
	end
	self.used, self.usedBy, self.items, self.handlers, self.questions = {}, {}, {}, {}, {}
	self.objective = nil
end

-- Everything on a door, note or locker that players touch goes through `use`.
function Run.wire(self: any)
	local level = self.level
	for id, door in level.doors do
		if door.kind ~= "open" then
			local anchor = level:use("door:" .. id, door.face * CFrame.new(0, 3.6, 0), "Open", { parent = door.model, reach = 6.5 })
			anchor.prompt.Enabled = not door.sealed
		end
	end
	for id, use in level.uses do
		use.prompt.Triggered:Connect(function(player: Player)
			self:use(id, player)
		end)
	end
end

function Run.begin(self: any, chapter: number)
	self.chapter = chapter
	local moved: any = self.moved
	if moved ~= nil then
		local _ = (moved :: any)(chapter)
	end
	self.result = nil
	self.takes = 0
	self.handlers, self.questions, self.used, self.usedBy = {}, {}, {}, {}
	local place = require(Places:FindFirstChild(`Chapter{chapter}`) :: any) :: any
	self.level = place.build(self.folder, self.origin, self)
	self.checkpoint = self.level.start * CFrame.new(0, 3, 0)
	self:wire()
	self.startedAt = Workspace:GetServerTimeNow()
	for player, member in self.members do
		member.takes, member.ran, member.whole, member.out = 0, false, true, false
		member.last, member.room = nil, nil
		member.safeUntil = os.clock() + GRACE
		self:brief(player)
	end
	self.director = Director.new(self)
	for player in self.members do
		task.spawn(Bodies.teleport, player, self:seat(player))
	end
	self:spawn(function()
		task.wait(1)
		place.play(self, self.level)
		if not self.result then
			self.result = { next = "on" }
		end
	end)
	self:spawn(function()
		local last = os.clock()
		while true do
			task.wait(STEP)
			local now = os.clock()
			local dt = math.clamp(now - last, 0.01, 0.5)
			last = now
			self:watch(dt)
			for _, monster in table.clone(self.monsters) do
				local fine, err = pcall(monster.step, monster, dt)
				if not fine then
					-- One of them failing must never take the chapter with it.
					warn(`[Run] {monster.kind}: {err}`)
					self:banish(monster)
				end
			end
			self.director:step(dt)
		end
	end)
end

-- What the chapter ended with goes on everybody's record.
function Run.score(self: any): number
	local seconds = Workspace:GetServerTimeNow() - self.startedAt
	for player, member in self.members do
		local record = Progress.finished(player, self.chapter, {
			seconds = seconds,
			takes = member.takes,
			ran = member.ran,
			whole = member.whole,
			crew = self:size(),
			challenges = self.challenges,
		})
		Net.event("Result"):FireClient(player, {
			chapter = self.chapter,
			seconds = seconds,
			takes = member.takes,
			record = record,
			last = self.chapter >= 6,
		})
	end
	return seconds
end

-- Runs chapter after chapter until the story, or the crew, is finished.
function Run.go(self: any, chapter: number)
	task.spawn(function()
		local at = chapter
		while not self.over do
			local ok, err = pcall(self.begin, self, at)
			if not ok then
				warn(`[Run] Chapter {at} wouldn't start: {err}`)
				break
			end
			while not self.result and not self.over do
				task.wait(STEP)
			end
			if self.over then
				break
			end
			local result = self.result
			self:settle()
			if result.next == "again" then
				self:tell("Toast", "again")
				self:tell("Fade", true)
				task.wait(1.5)
			elseif result.next == "lost" then
				self:tell("Toast", "lost")
				task.wait(5)
			else
				self:score()
				if result.ending then
					for player in self.members do
						Progress.ending(player, result.ending)
						Net.event("Ending"):FireClient(player, result.ending, { crew = self:size(), names = self:names() })
					end
					task.wait(3)
				else
					task.wait(if self.challenges.speedrun then 1.5 else 6)
				end
				at += 1
			end
			if result.next == "again" or not (result.ending or result.next == "lost" or at > 6) then
				self:tell("Fade", true)
				task.wait(0.6)
				self:clean()
			else
				break
			end
		end
		self:stop()
	end)
end

function Run.names(self: any): { string }
	local list = {}
	for _, player in self:players() do
		table.insert(list, player.DisplayName)
	end
	return list
end

function Run.stop(self: any)
	if self.over then
		return
	end
	self.over = true
	local left = self:players()
	self:clean()
	for _, player in left do
		self.members[player] = nil
		player:SetAttribute("Run", nil)
		Net.event("Run"):FireClient(player, { phase = "gone" })
	end
	self.folder:Destroy()
	if self.ended ~= nil then
		local ended: any = self.ended
		local _ = (ended :: any)(left)
	end
end

Run.Nav = Nav
Run.Data = Data
Run.Players = Players

return Run
