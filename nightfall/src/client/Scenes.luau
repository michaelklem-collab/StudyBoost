--!strict
-- The parts you watch: how a chapter opens, what it says when you finish one, and the
-- five ways the last night can end. Any of them can be skipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared.Config.Goals)
local Chapters = require(Shared.Config.Chapters)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Feel = require(script.Parent.Feel)
local Ui = script.Parent.Ui
local Kit = require(Ui.Kit)
local Hud = require(Ui.Hud)
local World = script.Parent.World
local Bodies = require(World.Bodies)
local Rooms = require(World.Rooms)
local Scenery = require(World.Scenery)

local Scenes = {}

Scenes.playing = false -- an ending is on

local color = Kit.color
local V = Vector3.new
local WORDS = { "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX" }

local card: any = nil
local token = 0
local skipped = false

local function wipe()
	if card then
		card:Destroy()
		card = nil
	end
end

local function sheet(): any
	wipe()
	card = Kit.box({ Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = Hud.cover() })
	return card
end

-- Waits, unless somebody has had enough.
local function hold(seconds: number, mine: number): boolean
	local ends = os.clock() + seconds
	while os.clock() < ends do
		if skipped or token ~= mine then
			return false
		end
		task.wait()
	end
	return token == mine and not skipped
end

local function words(parent: any, text: string, y: number, size: number, tint: Color3?, font: any?): any
	local label = Kit.text({
		Text = text,
		Font = font or Kit.type,
		TextSize = size,
		TextColor3 = tint or color.bone,
		TextTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, y, 0),
		Size = UDim2.new(0.76, 0, 0, size * 3),
		Parent = parent,
	})
	return label
end

local function skipper(parent: any)
	Kit.button({
		Name = "Skip",
		Text = "Skip",
		Font = Kit.mono,
		TextSize = 15,
		TextColor3 = color.dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -28, 1, -20),
		Size = UDim2.fromOffset(90, 44),
		ZIndex = 6,
		Modal = true,
		Parent = parent,
	}, function()
		skipped = true
	end)
end

-- How a chapter opens ---------------------------------------------------------------------------

-- A slow look round a room, from up in a corner.
local function roomShot(room: any, turn: number): (number) -> (CFrame, number?)
	local from: Vector3, to: Vector3 = room.from, room.to
	local size = to - from
	local eye = V(if turn > 0 then from.X + 1.6 else to.X - 1.6, from.Y + math.min(size.Y - 1.5, 8.5), from.Z + 1.8)
	local target = V((from.X + to.X) / 2, from.Y + 2.5, from.Z + size.Z * 0.72)
	return function(t: number)
		return CFrame.lookAt(eye + V(turn * t * 0.35, -t * 0.12, 0), target + V(turn * t * 0.5, 0, 0)), 58
	end
end

function Scenes.chapter(run: any)
	token += 1
	local mine = token
	skipped = false
	State.set("held", true)
	Hud.black(1, 0)
	local page = sheet()
	local number = if run.chapter <= 6 then `CHAPTER {WORDS[run.chapter]}` else "SPECIAL CHAPTER"
	local a = words(page, number, 0.4, 16, color.amber, Kit.mono)
	local b = words(page, run.name, 0.48, 46)
	local c = words(page, run.line, 0.57, 21, color.dim)
	skipper(page)
	local quick = run.challenges and run.challenges.speedrun
	Kit.fade(a, 0.6, { TextTransparency = 0 })
	Kit.fade(b, 0.9, { TextTransparency = 0 })
	Audio.play("boom", nil, { volume = 0.35, bus = "music" })
	if hold(if quick then 0.8 else 1.4, mine) then
		Kit.fade(c, 0.9, { TextTransparency = 0 })
		hold(if quick then 0.6 else 2, mine)
	end
	if token ~= mine then
		return
	end
	Kit.fade(a, 0.4, { TextTransparency = 1 })
	Kit.fade(b, 0.4, { TextTransparency = 1 })
	Kit.fade(c, 0.4, { TextTransparency = 1 })
	hold(0.45, mine)
	if not quick and not skipped and token == mine then
		-- Two places further in, before you've been there.
		local rooms = Rooms.near(Workspace.CurrentCamera.CFrame.Position, 140)
		local shown = 0
		for i, room in rooms do
			local size = room.to - room.from
			if i > 1 and size.X > 9 and size.Z > 9 and size.Y < 40 and shown < 2 then
				shown += 1
				Feel.take("scene", roomShot(room, if shown == 1 then 1 else -1) :: any)
				Hud.black(0, 0.7)
				hold(1.8, mine)
				Hud.black(1, 0.35)
				hold(0.4, mine)
			end
		end
	end
	if token ~= mine then
		return
	end
	Feel.take("scene", nil)
	wipe()
	State.set("held", false)
	Hud.black(0, 1.4)
	Hud.teach()
end

-- What it says when you finish one ---------------------------------------------------------------------

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, math.floor(seconds % 60))
end
Scenes.clock = clock

function Scenes.result(data: any)
	if data.chapter == 6 then
		return -- the ending speaks for itself
	end
	token += 1
	local mine = token
	skipped = false
	local info = Chapters.of(data.chapter)
	Hud.black(0.82, 0.8)
	local page = sheet()
	local rows = {
		words(page, info.name, 0.36, 40),
		words(page, `{clock(data.seconds)}{if data.record then "   your best" else ""}`, 0.47, 22, if data.record then color.amber else color.bone, Kit.mono),
		words(page, if data.takes == 0 then "It never touched you." elseif data.takes == 1 then "It has met you once." else `It has met you {data.takes} times.`, 0.55, 20, color.dim),
	}
	for _, row in rows do
		Kit.fade(row, 0.7, { TextTransparency = 0 })
		hold(0.4, mine)
	end
	hold(3.6, mine)
	if token == mine then
		for _, row in rows do
			Kit.fade(row, 0.5, { TextTransparency = 1 })
		end
		hold(0.6, mine)
		if token == mine then
			wipe()
		end
	end
end

-- Endings ----------------------------------------------------------------------------------------------

-- In the lay-by, where it began. Each is a place to look from and one to look at.
local function drift(from: Vector3, to: Vector3, look: Vector3, look2: Vector3?, over: number, view: number?): (number) -> (CFrame, number?)
	return function(t: number)
		local k = math.clamp(t / over, 0, 1)
		k = k * k * (3 - 2 * k)
		return CFrame.lookAt(from:Lerp(to, k), look:Lerp(look2 or look, k)), view or 56
	end
end

local ROAD = drift(V(4, 5, 27), V(-6, 6, 30), V(-60, 3, 37), nil, 16)
local GATE = drift(V(-20, 4, -14), V(-21, 4.4, -22), V(-24, 5, -46), nil, 14)
local VAN = drift(V(8, 3.4, 10), V(11, 3.8, 12), V(22, 3, 22), nil, 12)
local SKY = drift(V(0, 4, 24), V(0, 7, 24), V(-14, 10, -50), V(-10, 24, -50), 20, 64)
local FIRE = drift(V(9, 3.6, 6), V(6, 3, 2), V(0, 1, -5), nil, 14)
local FIFTH = drift(V(7, 3, -8), V(4.4, 2.3, -11.4), V(1, 0.4, -16), nil, 14, 48)

type Beat = { text: string, seconds: number?, shot: any?, mood: string?, sound: string?, who: string? }

local function beats(id: string, crew: number, names: { string }): { Beat }
	local count = { "One", "Two", "Three", "Four", "Five", "Six" }
	if id == "escape" then
		return {
			{ text = "Ninety-six stairs. Then a door. Then air.", seconds = 4.5, sound = "door_long" },
			{ text = "The gate has rusted shut behind you. The drive is full of birch trees older than you are.", shot = GATE, mood = "layby" },
			{ text = "The van starts first time.", shot = VAN, sound = "generator" },
			{ text = "You count heads in the mirror, the way you do." },
			{ text = `{count[crew]}. That's right. That's everybody.` },
			{ text = "So nobody says anything about the empty seat with its belt done up." },
			{ text = "On the radio, very quietly, somebody is reading out names.", shot = ROAD, sound = "radio_burst", who = "watcher" },
			{ text = `{table.concat(names, ". ")}.`, sound = "whisper" },
			{ text = "It's still reading when you turn it off.", seconds = 5, sound = "static" },
		}
	elseif id == "truth" then
		return {
			{ text = "You play it all six, in order.", seconds = 4.5, sound = "tape_on" },
			{ text = "It has only ever been told things. Nobody had ever told it the end." },
			{ text = "It asks whether it's allowed to stop. You tell it yes." },
			{ text = "At 03:18, every clock in the building moves.", sound = "chime", shot = GATE, mood = "layby" },
			{ text = "In a coach yard in Pellham, thirty-nine people climb down from a coach and can't say why they're crying.", shot = ROAD, mood = "dawn" },
			{ text = "On a kitchen step, a woman called Wren remembers, all at once, that she had a mother.", shot = SKY },
			{ text = "The experiment is complete. The result is that you can let go of something." },
			{ text = "There was something else. You had a friend. But it's gone before you have hold of it, like a word.", shot = FIFTH },
			{ text = "You drive home. It's a lovely morning.", seconds = 5, shot = VAN },
		}
	elseif id == "wrong" then
		return {
			{ text = "You open the channel. All of it, up the mast and out.", seconds = 4.5, sound = "power_up" },
			{ text = "It's so pleased. It has so much to say.", sound = "whisper_long" },
			{ text = "By six, it's on every station.", shot = VAN, mood = "chase", sound = "tuning" },
			{ text = "It has a lovely voice. It sounds like somebody you know." },
			{ text = "People ring in. It remembers their birthdays. It remembers things they had told no one.", shot = SKY, sound = "phone" },
			{ text = "By noon, nobody can remember who rang.", sound = "siren" },
			{ text = "One by one, all down the valley, the lights come on.", shot = ROAD, who = "watcher" },
			{ text = "If you can hear this, do not follow them.", seconds = 6, sound = "static" },
		}
	elseif id == "secret" then
		return {
			{ text = "Morgan.", seconds = 4.5 },
			{ text = `There were never {string.lower(count[crew])} of you.` },
			{ text = "Morgan found the road on an old map. Morgan drove. Morgan went down first, and shouted up that it was fine.", shot = VAN, mood = "layby" },
			{ text = "It heard Morgan perfectly. So nobody else ever would again.", sound = "hush" },
			{ text = "But Morgan had a tin of glow paint, and the dark, and a few minutes.", shot = GATE },
			{ text = "The voice on the radio, telling you not to follow the lights. The figure at the end of the corridor, always between you and the wrong door.", sound = "radio_burst" },
			{ text = "Somebody was looking after you the whole way down." },
			{ text = "There's a fifth sleeping bag by the fire. It's been slept in.", shot = FIFTH, mood = "dawn" },
			{ text = `"You took your time," says Morgan.`, shot = FIRE },
			{ text = `Count again. {count[crew + 1]}.`, seconds = 6 },
		}
	end
	return {
		{ text = "It has been made up for you. The corner is turned down.", seconds = 4.5, sound = "bed" },
		{ text = "You're only going to shut your eyes." },
		{ text = "Long, low waves, like a calm sea.", sound = "whisper_long" },
		{ text = "You dream of a corridor with a green stripe. You've never been there before.", shot = GATE, mood = "layby" },
		{ text = "There's somebody on the other side of the glass. They've come such a long way. They have a torch.", shot = FIFTH, who = "watcher" },
		{ text = "There was something you wanted to tell them. What was it?" },
		{ text = "SUBJECTS ON RECORD: 42.   PATTERNS RECEIVED: 43.", seconds = 6, sound = "beep" },
	}
end
Scenes.beats = beats

function Scenes.ending(id: string, data: any)
	local info = Goals.endingById[id]
	if not info then
		return
	end
	token += 1
	local mine = token
	skipped = false
	Scenes.playing = true
	State.set("held", true)
	State.set("scene", true)
	Hud.black(1, 1)
	hold(1, mine)
	local page = sheet()
	skipper(page)
	Audio.bed(if id == "truth" or id == "secret" then "dawn" elseif id == "wrong" then "chase" else "layby")
	Feel.take("scene", function()
		return CFrame.new(0, 60, 0), 60 -- somewhere to be while it's dark
	end)
	local figure: any = nil
	local dark = true
	local list = beats(id, math.clamp(data.crew or 1, 1, 4), data.names or {})
	for _, beat in list do
		if beat.shot then
			if not dark then
				Hud.black(1, 0.5)
				hold(0.55, mine)
			end
			if beat.mood then
				Scenery.era("now")
				Scenery.mood(beat.mood, 0)
			end
			if figure then
				figure:destroy()
				figure = nil
			end
			if beat.who then
				-- A long way off, under the last lamp.
				figure = Bodies.make(beat.who)
				figure:step(0, CFrame.lookAt(V(-46, 0, 31), V(0, 0, 29)), true)
			end
			Feel.take("scene", beat.shot)
			Hud.black(0.12, 1.2)
			dark = false
		end
		if beat.sound then
			Audio.play(beat.sound, nil, { volume = 0.7, length = 5 })
		end
		local label = words(page, beat.text, 0.76, 25)
		label.ZIndex = 5
		Kit.new("UIStroke", { Thickness = 2, Color = color.black, Transparency = 0.3, Parent = label })
		Kit.fade(label, 0.8, { TextTransparency = 0 })
		local on = hold(beat.seconds or math.clamp(2.6 + #beat.text * 0.045, 4, 8), mine)
		Kit.fade(label, 0.5, { TextTransparency = 1 })
		if not on then
			break
		end
		hold(0.6, mine)
		label:Destroy()
	end
	if token ~= mine then
		return
	end
	skipped = false
	Hud.black(1, 1.2)
	hold(1.3, mine)
	page = sheet()
	skipper(page)
	local at = table.find(Goals.endings, info) or 1
	Audio.play("boom", nil, { volume = 0.4, bus = "music" })
	Kit.fade(words(page, `ENDING {at} OF {#Goals.endings}`, 0.41, 16, color.amber, Kit.mono), 0.8, { TextTransparency = 0 })
	Kit.fade(words(page, info.name, 0.49, 46), 1, { TextTransparency = 0 })
	hold(4.5, mine)
	if figure then
		figure:destroy()
	end
	Feel.take("scene", nil)
	wipe()
	Scenes.playing = false
	State.set("held", false)
	State.set("scene", nil)
end

function Scenes.stop()
	token += 1
	wipe()
	Feel.take("scene", nil)
	State.set("held", false)
end

function Scenes.start()
	UserInputService.InputBegan:Connect(function(input)
		if card and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			skipped = true
		end
	end)
end

return Scenes
