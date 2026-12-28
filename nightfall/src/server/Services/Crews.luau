--!strict
-- Who is going down with whom. A crew waits by the fire, then becomes a run. A crew that
-- is already underground can still be joined: you come round at their last checkpoint.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Chapters = require(Shared.Config.Chapters)
local Goals = require(Shared.Config.Goals)
local Data = require(script.Parent.Data)
local Bodies = require(script.Parent.Bodies)
local Run = require(script.Parent.Parent.Run.Run)

local MAX = 4
local SLOTS = 12
local GAP = 1600 -- studs between runs, well out of anyone's sight or earshot

export type Crew = {
	id: number,
	leader: Player,
	members: { Player },
	chapter: number,
	run: any,
	private: boolean?, -- nobody new
	known: { [number]: boolean }, -- everyone who has been in it, so they can come back
}

local Crews = {}

local crews: { [number]: Crew } = {}
local slots: { [number]: boolean } = {}
local serial = 0

function Crews.of(player: Player): Crew?
	for _, crew in crews do
		if table.find(crew.members, player) then
			return crew
		end
	end
	return nil
end

function Crews.get(id: number?): Crew?
	return if id then crews[id] else nil
end

function Crews.all(): { [number]: Crew }
	return crews
end

function Crews.runOf(player: Player): any
	local crew = Crews.of(player)
	return if crew then crew.run else nil
end

local function publish()
	for _, viewer in Players:GetPlayers() do
		local list: { any } = {}
		for id, crew in crews do
			local names, ids = {}, {}
			for _, member in crew.members do
				table.insert(ids, member.UserId)
				table.insert(names, member.DisplayName)
			end
			table.insert(list, {
				id = id,
				leader = crew.leader.DisplayName,
				names = names,
				ids = ids,
				chapter = crew.chapter,
				running = crew.run ~= nil,
				full = #crew.members >= MAX,
				private = crew.private == true,
				mine = table.find(crew.members, viewer) ~= nil,
				lead = crew.leader == viewer,
				known = crew.known[viewer.UserId] == true,
			})
		end
		table.sort(list, function(a: any, b: any)
			return a.id < b.id
		end)
		Net.event("Crews"):FireClient(viewer, list)
	end
end
Crews.publish = publish

local function make(player: Player): Crew
	serial += 1
	local profile = Data.get(player)
	local crew: Crew = {
		id = serial,
		leader = player,
		members = { player },
		chapter = if profile then profile.resume else 1,
		run = nil,
		known = { [player.UserId] = true },
	}
	crews[serial] = crew
	return crew
end

function Crews.leave(player: Player)
	local crew = Crews.of(player)
	if not crew then
		return
	end
	table.remove(crew.members, table.find(crew.members, player) :: number)
	if crew.run then
		crew.run:remove(player)
	end
	if #crew.members == 0 then
		crews[crew.id] = nil
	elseif crew.leader == player then
		crew.leader = crew.members[1]
	end
	publish()
end

-- id 0 makes a new crew.
function Crews.join(player: Player, id: number): (boolean, string?)
	local now = Crews.of(player)
	if now and now.id == id then
		return true, nil
	end
	if now and now.run then
		return false, "You're already down there."
	end
	if id == 0 then
		Crews.leave(player)
		make(player)
		publish()
		return true, nil
	end
	local crew = crews[id]
	if not crew then
		return false, "They've gone."
	elseif #crew.members >= MAX then
		return false, "That crew is full."
	elseif crew.private and not (crew.run and crew.known[player.UserId]) then
		return false, "They want to be left alone."
	end
	Crews.leave(player)
	table.insert(crew.members, player)
	crew.known[player.UserId] = true
	if crew.run then
		crew.run:add(player)
	end
	publish()
	return true, nil
end

local function freeSlot(): number?
	for i = 1, SLOTS do
		if not slots[i] then
			return i
		end
	end
	return nil
end

-- Whether they could start this now, and if not, why.
function Crews.check(player: Player, chapter: number): (boolean, string?)
	local profile = Data.get(player)
	local info = Chapters.of(chapter)
	if not profile or not info then
		return false, "Not ready yet."
	end
	if chapter == 7 then
		if not Chapters.shiftOpen(os.time()) then
			return false, "The Night Shift opens Friday to Sunday, and all through October."
		end
	elseif chapter > profile.chapter then
		return false, "You haven't got that far."
	end
	local crew = Crews.of(player)
	if crew and crew.leader ~= player then
		return false, `{crew.leader.DisplayName} decides when to go.`
	elseif crew and crew.run then
		return false, "You're already down there."
	elseif not freeSlot() then
		return false, "Every way in is taken. Join a crew, or wait a minute."
	end
	return true, nil
end

function Crews.start(player: Player, chapter: number, picked: any): (boolean, string?)
	local can, why = Crews.check(player, chapter)
	if not can then
		return false, why
	end
	local crew = Crews.of(player) or make(player)
	local slot = freeSlot() :: number
	local challenges: any = {}
	if type(picked) == "table" then
		for id in Goals.challengeById do
			challenges[id] = picked[id] == true or nil
		end
	end
	slots[slot] = true
	crew.chapter = chapter
	local run = Run.new(slot, Vector3.new(slot * GAP, 0, 0), challenges)
	crew.run = run
	for _, member in crew.members do
		run:add(member)
	end
	run.moved = function(at: number)
		crew.chapter = at
		publish()
	end
	run.ended = function(left: { Player })
		slots[slot] = nil
		crew.run = nil
		-- Everybody back to the Halt.
		for _, member in left do
			local home = Bodies.home
			if member.Parent and home then
				task.spawn(Bodies.teleport, member, home(member), false)
			end
		end
		publish()
	end
	run:go(chapter)
	publish()
	return true, nil
end

-- Out of the run but still in the lobby, and still able to go back in.
function Crews.quit(player: Player)
	local crew = Crews.of(player)
	if crew and crew.run then
		Crews.leave(player)
		if Bodies.home then
			Bodies.teleport(player, Bodies.home(player))
		end
	end
end

function Crews.begin()
	Players.PlayerRemoving:Connect(function(player)
		Crews.leave(player)
		task.defer(publish)
	end)
end

return Crews
