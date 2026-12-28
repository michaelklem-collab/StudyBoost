--!strict
-- Running the lobby. Walking onto a bus puts you in its crew; whoever was first says where
-- it goes; the doors come down and five seconds later you're there. Also the boards, the
-- desks, and a telephone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Chapters = require(Shared.Config.Chapters)
local Crews = require(script.Parent.Crews)
local Bodies = require(script.Parent.Bodies)
local Progress = require(script.Parent.Progress)

local Halt = {}

Halt.LEAVE = 5 -- seconds between the doors and the road

export type Bay = { id: number, room: string, crew: number?, leaving: boolean, chapter: number? }

local lobby: any
local bays: { Bay } = {}
local on: { [Player]: Bay } = {} -- who is standing in which
local rode: { [Player]: boolean } = {} -- in their crew only because they got on
local photo: { [Player]: number } = {}
Halt.bays, Halt.on = bays, on

local function say(player: Player, words: string, seconds: number?)
	Net.event("Say"):FireClient(player, "", words, seconds or 4)
end

-- Everybody who isn't down there.
local function here(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if not Crews.runOf(player) and Bodies.root(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function sound(name: string, at: Vector3, extra: any?)
	for _, player in here() do
		Net.event("Sound"):FireClient(player, name, at, extra)
	end
end

local function aboard(bay: Bay): { Player }
	local list = {}
	for player, which in on do
		if which == bay and player.Parent then
			table.insert(list, player)
		end
	end
	return list
end

-- Getting on and off --------------------------------------------------------------------------------

local function off(player: Player, bay: Bay, why: string?)
	-- Back out onto the hall floor, looking at the door they can't use.
	local door = lobby.doors[bay.room]
	Bodies.place(player, CFrame.lookAt(door.at + Vector3.new(-6, 3, 0), door.at + Vector3.new(0, 3, 0)))
	if why then
		say(player, why)
	end
end

local function board(player: Player, bay: Bay)
	local mine = Crews.of(player)
	local crew = Crews.get(bay.crew)
	if bay.leaving then
		if not (mine and mine.id == bay.crew) then
			off(player, bay, "That one is leaving.")
			return
		end
	elseif not crew or crew.run then
		-- An empty bus. A crew can only wait on one.
		local elsewhere = false
		for _, other in bays do
			elsewhere = elsewhere or (mine ~= nil and other ~= bay and other.crew == mine.id)
		end
		if not mine or elsewhere then
			Crews.join(player, 0)
			rode[player] = true
			mine = Crews.of(player)
		end
		bay.crew = (mine :: any).id
	elseif not mine or mine.id ~= crew.id then
		local ok, why = Crews.join(player, crew.id)
		if not ok then
			off(player, bay, why)
			return
		end
		rode[player] = true
	end
	on[player] = bay
	local now = Crews.of(player) :: any
	Net.event("Sound"):FireClient(player, "chime", nil, { volume = 0.4 })
	if now.leader == player then
		say(player, `Bay {bay.id}. Use the machine by the driver to choose where to go.`, 5)
	else
		say(player, `Bay {bay.id}. {now.leader.DisplayName} decides where to go.`, 5)
	end
end

local function alight(player: Player, bay: Bay)
	on[player] = nil
	local crew = Crews.of(player)
	if rode[player] then
		rode[player] = nil
		if crew and crew.id == bay.crew and not crew.run then
			Crews.leave(player)
		end
	end
	if not bay.leaving and #aboard(bay) == 0 then
		bay.crew = nil
	end
end

local function bayAt(at: Vector3): Bay?
	local room = lobby:roomAt(at)
	if room then
		for _, bay in bays do
			if bay.room == room.id then
				return bay
			end
		end
	end
	return nil
end

function Halt.step()
	for _, player in Players:GetPlayers() do
		local was = on[player]
		if Crews.runOf(player) then
			on[player], rode[player] = nil, nil
			continue
		end
		local root = Bodies.root(player)
		local now = if root then bayAt(root.Position) else nil
		if now ~= was then
			if was then
				alight(player, was)
			end
			if now then
				board(player, now)
			end
		elseif was and was.crew and not was.leaving then
			-- Left it from the menu, or joined another: this isn't their bus any more.
			local crew = Crews.of(player)
			if not crew or crew.id ~= was.crew then
				on[player], rode[player] = nil, nil
				off(player, was, "You've left that crew.")
			end
		end
	end
	for _, bay in bays do
		local crew = Crews.get(bay.crew)
		if bay.crew and not bay.leaving and (not crew or crew.run or #aboard(bay) == 0) then
			bay.crew = nil
			-- Anyone still sat there is waiting for a different one now.
			for _, player in aboard(bay) do
				on[player], rode[player] = nil, nil
			end
		end
	end
end

-- Leaving ---------------------------------------------------------------------------------------------------

local function reopen(bay: Bay)
	bay.leaving, bay.chapter = false, nil
	for _, lamp in lobby.lamps do
		if lamp.zone == bay.room then
			lamp.model:SetAttribute("Red", nil)
		end
	end
	if lobby:swing(bay.room, true) then
		sound("shutter", lobby.doors[bay.room].at, { volume = 0.5 })
	end
end

-- Off a bus this starts at once, as the menu always has. On one, the bus takes you.
function Halt.depart(player: Player, chapter: number, challenges: any): (boolean, string?)
	local bay = on[player]
	if not bay then
		for _, other in bays do
			local crew = Crews.get(other.crew)
			if other.leaving and crew and table.find(crew.members, player) then
				return false, "It's leaving."
			end
		end
		return Crews.start(player, chapter, challenges)
	elseif bay.leaving then
		return false, "It's leaving."
	end
	local ok, why = Crews.check(player, chapter)
	if not ok then
		return false, why
	end
	local id = bay.crew
	bay.leaving, bay.chapter = true, chapter
	local door = lobby.doors[bay.room]
	if lobby:swing(bay.room, false) then
		sound("shutter", door.at)
	end
	for _, lamp in lobby.lamps do
		if lamp.zone == bay.room then
			lamp.model:SetAttribute("Red", true)
		end
	end
	for _, rider in aboard(bay) do
		say(rider, `{Chapters.of(chapter).name}. {Chapters.of(chapter).line}`, Halt.LEAVE)
		Net.event("Sound"):FireClient(rider, "generator", nil, { volume = 0.6, length = Halt.LEAVE })
	end
	task.spawn(function()
		for _ = 1, Halt.LEAVE do
			for _, rider in aboard(bay) do
				Net.event("Scare"):FireClient(rider, "shake", { power = 0.22 })
			end
			task.wait(1)
		end
		local crew = Crews.get(id)
		if crew and not crew.run then
			-- The first one may have gone; somebody else has the seat now.
			local went, problem = Crews.start(crew.leader, chapter, challenges)
			if not went then
				for _, rider in aboard(bay) do
					say(rider, problem or "It won't start.")
				end
			else
				bay.crew = nil
				for _, rider in aboard(bay) do
					on[rider], rode[rider] = nil, nil
				end
				task.wait(3) -- until they've been taken out of it
			end
		end
		reopen(bay)
	end)
	return true, nil
end

-- The boards -----------------------------------------------------------------------------------------------------

local function write(label: TextLabel, words: string)
	if label.Text ~= words then
		label.Text = words
	end
end

local function pad(words: string, long: number): string
	local cut = string.sub(words, 1, long)
	return cut .. string.rep(" ", long - #cut)
end

function Halt.boards()
	local lines = { pad("BAY", 6) .. pad("GOING TO", 25) .. pad("CREW", 10) .. "STATUS" }
	for i, bay in bays do
		local crew = Crews.get(bay.crew)
		local n = if crew then #crew.members else 0
		local status = if bay.leaving then "LEAVING" elseif not crew then "EMPTY" elseif crew.private then "PRIVATE" elseif n >= 4 then "FULL" else "BOARDING"
		local where = if bay.chapter then Chapters.of(bay.chapter).name elseif crew then "NOT DECIDED" else "-"
		table.insert(lines, pad(tostring(i), 6) .. pad(where, 25) .. pad(`{n} / 4`, 10) .. status)
		write(
			lobby.live.bays[i],
			if bay.leaving
				then "LEAVING"
				elseif crew and crew.private then `{crew.leader.DisplayName}\nPRIVATE`
				elseif crew then `{crew.leader.DisplayName}   {n} / 4\n{if n >= 4 then "FULL" else "WALK ON TO JOIN"}`
				else "WALK ON TO START\nA CREW"
		)
	end
	local parties, people = 0, 0
	for _, crew in Crews.all() do
		if crew.run then
			parties += 1
			people += #crew.members
		end
	end
	table.insert(lines, if parties == 0 then "NOBODY IS DOWN THERE. AS FAR AS WE KNOW." else `DOWN THERE NOW: {people} IN {parties} {if parties == 1 then "CREW" else "CREWS"}. ASK AT THE DESK.`)
	write(lobby.live.board, table.concat(lines, "\n"))

	local now = os.time()
	if Chapters.shiftOpen(now) then
		write(lobby.live.shift, "THE NIGHT SHIFT\n\nOPEN NOW")
	else
		local hours = 0
		while hours < 24 * 7 and not Chapters.shiftOpen(now + hours * 3600) do
			hours += 1
		end
		write(lobby.live.shift, `THE NIGHT SHIFT\n\nOPENS IN {if hours >= 24 then `{hours // 24}D ` else ""}{hours % 24}H`)
	end
end

local function times(chapter: number)
	local lines = { "QUICKEST", Chapters.of(chapter).name, "" }
	local rows = Progress.board(chapter)
	for i = 1, 8 do
		local row = rows[i]
		local seconds = if row then row.ms / 1000 else 0
		table.insert(lines, if row then pad(tostring(i), 3) .. pad(row.name, 18) .. string.format("%d:%04.1f", seconds // 60, seconds % 60) else pad(tostring(i), 3) .. "-")
	end
	write(lobby.live.times, table.concat(lines, "\n"))
end

-- The telephone ------------------------------------------------------------------------------------------------------

local CALLS = {
	"Is that the Halt? Have they set off yet? Only we've been waiting since 1997.",
	"Don't get on the one with the driver.",
	"It's me. I'm still by the fire. Who's that with you?",
	"The number you have called has been keeping you.",
	"Forty-one. Forty-one. Forty-one. Forty-two.",
	"You left your coat. It's walking about.",
	"Could you ask whoever is behind you to come to the phone?",
	"This is Hale. If the lights go, count each other. Then count again.",
	"Your name was on the board before you came in.",
}
local ringing = false
local last = 0

function Halt.ring()
	local at = lobby.uses.phone.anchor.Position
	ringing = true
	for _ = 1, 5 do
		if not ringing then
			return
		end
		sound("phone", at, { length = 1.9 })
		task.wait(3)
	end
	ringing = false
end

local function pickup(player: Player)
	local at = lobby.uses.phone.anchor.Position
	sound("phone_up", at)
	if not ringing then
		say(player, "No tone. Just somebody not speaking.")
		return
	end
	ringing = false
	last = last % #CALLS + 1
	Net.event("Sound"):FireClient(player, "static", at, { length = 3, volume = 0.6 })
	Net.event("Say"):FireClient(player, "TELEPHONE", CALLS[last], 6)
end

-- Desks -----------------------------------------------------------------------------------------------------------------

local function machine(player: Player, bay: Bay)
	local crew = Crews.of(player)
	if on[player] ~= bay or not crew or crew.id ~= bay.crew then
		return
	elseif crew.leader ~= player then
		say(player, `{crew.leader.DisplayName} decides where to go.`)
	elseif bay.leaving then
		say(player, "It's leaving.")
	else
		Net.event("Open"):FireClient(player, "desk", "chapters")
	end
end

local function lock(player: Player, bay: Bay)
	local crew = Crews.of(player)
	if on[player] ~= bay or not crew or crew.id ~= bay.crew then
		return
	elseif crew.leader ~= player then
		say(player, `Only {crew.leader.DisplayName} can do that.`)
		return
	end
	crew.private = not crew.private
	Net.event("Sound"):FireClient(player, "switch")
	for _, rider in aboard(bay) do
		say(rider, if crew.private then "Nobody else can get on." else "Anybody can get on.", 3)
	end
	Crews.publish()
end

function Halt.start(level: any)
	lobby = level
	table.clear(bays)
	for i = 1, #lobby.live.bays do
		bays[i] = { id = i, room = `bay{i}`, crew = nil, leaving = false, chapter = nil }
	end
	local function use(id: string, fn: (Player) -> ())
		lobby.uses[id].prompt.Triggered:Connect(function(player: Player)
			-- Never on their word alone that they're near it.
			local root = Bodies.root(player)
			if root and not Crews.runOf(player) and (root.Position - lobby.uses[id].anchor.Position).Magnitude < 16 then
				fn(player)
			end
		end)
	end
	for _, page in { "crew", "shop", "evidence", "records" } do
		use(page, function(player)
			Net.event("Open"):FireClient(player, "desk", page)
		end)
	end
	use("phone", pickup)
	use("booth", function(player)
		if os.clock() - (photo[player] or -100) > 14 then
			photo[player] = os.clock()
			Net.event("Scare"):FireClient(player, "booth")
		end
	end)
	for i, bay in bays do
		use(`go:{i}`, function(player)
			machine(player, bay)
		end)
		use(`lock:{i}`, function(player)
			lock(player, bay)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		on[player], rode[player], photo[player] = nil, nil, nil
	end)
	task.spawn(function()
		local n = 0
		while true do
			Halt.step()
			n += 1
			if n % 3 == 0 then
				Halt.boards()
			end
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		local chapter = 0
		while true do
			chapter = chapter % 7 + 1
			times(chapter)
			task.wait(10)
		end
	end)
	task.spawn(function()
		local seed = Random.new()
		while true do
			task.wait(seed:NextNumber(70, 160))
			if #here() > 0 then
				Halt.ring()
			end
		end
	end)
end

return Halt
