--!strict
-- Every sound in the game. These use files that ship inside the Roblox client, pitched
-- to taste, so the game makes noise with no uploads. Replace any `id` with
-- "rbxassetid://..." once you have your own. A missing sound is silent, never an error.

export type Sound = { id: string, volume: number, speed: number }

local PING = "rbxasset://sounds/electronicpingshort.wav"

local effects: { [string]: Sound } = {
	tap = { id = PING, volume = 0.25, speed = 1.6 },
	coin = { id = PING, volume = 0.3, speed = 2 },
	gem = { id = PING, volume = 0.4, speed = 1.3 },
	boop = { id = "rbxasset://sounds/bass.wav", volume = 0.6, speed = 1.8 },
	bounce = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.6, speed = 0.7 },
	splat = { id = "rbxasset://sounds/splat.wav", volume = 0.6, speed = 1 },
	warn = { id = "rbxasset://sounds/bass.wav", volume = 0.7, speed = 0.8 },
	win = { id = "rbxasset://sounds/victory.wav", volume = 0.5, speed = 1.1 },
	nope = { id = "rbxasset://sounds/bass.wav", volume = 0.4, speed = 0.6 },
	swoosh = { id = "rbxasset://sounds/swordslash.wav", volume = 0.35, speed = 0.7 },
	land = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.7, speed = 0.8 },
	honk = { id = PING, volume = 0.7, speed = 0.55 },
	rumble = { id = "rbxasset://sounds/bass.wav", volume = 0.8, speed = 0.4 },
}

-- Songs for the little music box: semitones above the root, with "." for a rest.
-- `lead` and `bass` run together; `speed` is notes per second.
export type Song = { lead: { string }, bass: { string }, speed: number, root: number, volume: number }

local function notes(text: string): { string }
	return string.split(text, " ")
end

local songs: { [string]: Song } = {
	home = {
		lead = notes("7 . 12 . 11 . 7 . 4 . 7 . 9 . . . 5 . 9 . 12 . 9 . 7 . 4 . 2 . . ."),
		bass = notes("0 . . . 7 . . . 0 . . . 7 . . . 5 . . . 9 . . . 7 . . . -5 . . ."),
		speed = 4.5,
		root = 0.75,
		volume = 0.1,
	},
	night = {
		lead = notes("12 . . 7 . . 3 . . 7 . . 10 . . 7 . . 2 . . 5 . ."),
		bass = notes("0 . . . . . -4 . . . . . -2 . . . . . -5 . . . . ."),
		speed = 4,
		root = 0.65,
		volume = 0.09,
	},
	-- Wide open country: slow, warm, with room to breathe.
	wilds = {
		lead = notes("0 . . 7 . . 12 . 11 . 7 . . . . . 4 . . 9 . . 7 . 5 . 2 . . . . . 0 . . 7 . . 14 . 12 . 9 . . . . . 11 . 7 . 4 . 2 . 4 . . . . . . ."),
		bass = notes("-12 . . . . . . . -5 . . . . . . . -8 . . . . . . . -10 . . . . . . ."),
		speed = 4,
		root = 0.7,
		volume = 0.09,
	},
	-- A small waltz: eight beats and a rest.
	haven = {
		lead = notes("4 . 7 . 12 . 11 . . 9 . 7 . 4 . 7 . . 5 . 9 . 14 . 12 . . 11 . 7 . 9 . . . ."),
		bass = notes("0 . . 7 . . 4 . . -3 . . 4 . . 0 . . 5 . . 12 . . 9 . . 7 . . 2 . . . . ."),
		speed = 5,
		root = 0.75,
		volume = 0.09,
	},
	jungle = {
		lead = notes("0 3 . 7 . 5 3 . 0 3 . 10 . 7 5 . 0 3 . 7 . 12 10 . 7 . 5 3 . 0 . ."),
		bass = notes("-12 . . -12 . . -5 . -12 . . -12 . . -5 . -9 . . -9 . . -2 . -7 . . -7 . -5 . ."),
		speed = 7,
		root = 0.85,
		volume = 0.1,
	},
	-- Glass bells and a lot of silence.
	frostfall = {
		lead = notes("12 . . 19 . 16 . . 14 . . 7 . . . . 11 . . 19 . 14 . . 12 . . . . . . . 9 . . 16 . 14 . . 12 . . 5 . . . . 7 . 11 . 14 . 19 . 24 . . . . . . ."),
		bass = notes("-12 . . . -5 . . . -8 . . . . . . . -5 . . . 2 . . . -12 . . . . . . . -3 . . . 4 . . . -7 . . . . . . . -5 . . . 2 . . . -12 . . . . . . ."),
		speed = 4.6,
		root = 0.95,
		volume = 0.08,
	},
	-- An arpeggio that has been awake for three days.
	glitchcity = {
		lead = notes("0 7 12 15 12 7 3 7 0 7 12 17 12 7 3 7 -2 5 10 14 10 5 2 5 -4 3 8 12 15 12 8 3 0 7 12 15 19 . 15 . 12 . 10 . 7 . . ."),
		bass = notes("-12 . . -12 . . -12 . -12 . . -12 . -5 . . -14 . . -14 . . -14 . -16 . . -16 . . -9 . -12 . . -12 . . -12 . -12 . -5 . -12 . . ."),
		speed = 9,
		root = 0.8,
		volume = 0.075,
	},
	panic = {
		lead = notes("0 1 0 1 3 1 0 . 6 5 3 1 0 . 0 ."),
		bass = notes("-12 . -12 . -12 . -12 . -11 . -11 . -11 . -11 ."),
		speed = 11,
		root = 0.9,
		volume = 0.12,
	},
}

return { ping = PING, wind = "rbxasset://sounds/action_falling.mp3", effects = effects, songs = songs }
