--!nonstrict
-- The score. With uploaded tracks (Config.SOUNDS.music_...) it plays those; until then a small
-- band of built-in samples plays the same tunes note by note, so there is music from day one.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Settings = require(script.Parent.Settings)
local M = {}
local group = Instance.new("SoundGroup")
group.Name, group.Volume = "Music", 0.5
group.Parent = SoundService

-- form: how the tune goes through its rounds. f everything, h lead an octave up, l an octave
-- down, d bass and drums, r bass alone; move: by how many semitones each round is shifted.
-- semitones above the root, one number per eighth; false is a rest. Written for this game.
local X = false
M.TUNES = {
	menu = { bpm = 84, root = 0, loop = true, vol = 0.55, form = "flrfhd", move = { 0, 0, 3, 3, 0, -2 },
		lead = { 12, X, X, 15, X, X, 19, X, 17, X, X, 15, X, X, 14, X, 12, X, X, 15, X, X, 22, X, 20, X, 19, X, 17, X, X, X },
		bass = { 0, X, X, X, 0, X, X, X, -4, X, X, X, -4, X, X, X, -7, X, X, X, -7, X, X, X, -5, X, X, X, -5, X, X, X },
		drum = "x...o...x...o..." },
	battle = { bpm = 132, root = 0, loop = true, vol = 0.32, form = "dfdlfhrd", move = { 0, 0, 3, 3, -2, -2, 0, 5 },
		lead = { 0, X, 3, X, 7, X, 3, X, 0, X, 3, X, 8, X, 7, X, 0, X, 3, X, 7, X, 10, X, 12, X, 10, X, 8, X, 7, X },
		bass = { 0, X, 0, 0, X, 0, 0, X, -4, X, -4, -4, X, -4, -4, X, -7, X, -7, -7, X, -7, -7, X, -5, X, -5, -5, X, -5, -2, X },
		drum = "x.ho..hox.hox.ho" },
	final = { bpm = 156, root = 2, loop = true, vol = 0.45, form = "ffhdfh", move = { 0, 2, 0, 3, 3, 5 },
		lead = { 12, 12, X, 12, 15, X, 12, X, 14, 14, X, 14, 17, X, 14, X, 15, 15, X, 15, 19, X, 15, X, 17, X, 19, X, 20, X, 23, X },
		bass = { 0, X, 0, X, 0, X, 0, X, -2, X, -2, X, -2, X, -2, X, -4, X, -4, X, -4, X, -4, X, -5, X, -5, X, -5, X, -5, X },
		drum = "x.hoxxhox.hoxxoo" },
	victory = { bpm = 120, root = 5, vol = 0.8, form = "f", move = { 0 },
		lead = { 0, 0, 0, 4, X, 7, X, 4, 7, X, X, 12, X, X, X, X, 9, X, 9, X, 12, X, 14, X, 16, X, X, X, 12, X, X, X, 16, X, X, 14, 12, X, 16, X, 19, X, X, X, X, X, X, X },
		bass = { 0, X, 0, X, 0, X, 0, X, 0, X, X, X, 0, X, X, X, -7, X, X, X, -7, X, X, X, -5, X, X, X, -5, X, X, X, 0, X, X, X, -5, X, X, X, 0, X, X, X, 0, X, X, X },
		drum = "x.oox.o.x...x.oo" },
	defeat = { bpm = 72, root = -2, vol = 0.6, form = "f", move = { 0 },
		lead = { 12, X, X, X, 10, X, X, X, 8, X, X, X, 7, X, X, X, 8, X, 7, X, 5, X, 3, X, 2, X, X, X, 0, X, X, X },
		bass = { 0, X, X, X, X, X, X, X, -4, X, X, X, X, X, X, X, -7, X, X, X, X, X, X, X, -5, X, X, X, -12, X, X, X },
		drum = "x.......x......." },
}
local VOICE = { lead = { "electronicpingshort.wav", 0.22, 0.62 }, bass = { "electronicpingshort.wav", 0.4, 0.155 }, x = { "impact_explosion_03.ogg", 0.16, 2.6 }, o = { "volume_slider.ogg", 0.4, 0.8 }, h = { "clickfast.wav", 0.12, 2.2 } }
local pool, nextOne = {}, 0
local function note(voice: string, semitone: number, vol: number)
	nextOne = nextOne % 14 + 1
	local s = pool[nextOne]
	if not s then
		s = Instance.new("Sound")
		s.SoundGroup = group
		s.Parent = SoundService
		pool[nextOne] = s
	end
	local v = VOICE[voice]
	s.SoundId, s.Volume, s.PlaybackSpeed = "rbxasset://sounds/" .. v[1], v[2] * vol, v[3] * 2 ^ (semitone / 12)
	s:Play()
end

local track: Sound? = nil
local now = nil :: string?
local step, due = 0, 0
-- name of a tune, or nil for silence
function M.play(name: string?)
	if name == now then
		return
	end
	now, step, due = name, 0, os.clock() + 0.1
	if track then
		track:Destroy()
		track = nil
	end
	local id = name and Config.SOUNDS["music_" .. name] or 0
	if name and id ~= 0 then
		local s = Instance.new("Sound")
		s.SoundId, s.Looped, s.Volume, s.SoundGroup = "rbxassetid://" .. id, M.TUNES[name].loop == true, 0.5, group
		s.Parent = SoundService
		s:Play()
		track = s
	end
end
function M.playing(): string?
	return now
end

function M.update()
	local v = Settings.get("music") * Settings.get("volume")
	if math.abs(group.Volume - v) > 0.001 then
		group.Volume = v
	end
	local t = now and M.TUNES[now]
	if not t or track or v <= 0 or os.clock() < due then
		return
	end
	local eighth = 30 / t.bpm
	due = if os.clock() - due > eighth then os.clock() + eighth else due + eighth -- after a stall go on, do not catch up
	local n = #t.lead
	if step >= n and not t.loop then
		now = nil
		return
	end
	local i, round = step % n + 1, step // n % #t.form + 1
	step += 1
	local how = string.sub(t.form, round, round)
	local root = t.root + t.move[round]
	if t.lead[i] and how ~= "d" and how ~= "r" then
		note("lead", root + t.lead[i] + (if how == "h" then 12 elseif how == "l" then -12 else 0), t.vol)
	end
	if t.bass[i] then
		note("bass", root + t.bass[i], t.vol)
	end
	local d = string.sub(t.drum, (i - 1) % #t.drum + 1, (i - 1) % #t.drum + 1)
	if d ~= "." and how ~= "r" then
		note(d, 0, t.vol)
	end
end
return M
