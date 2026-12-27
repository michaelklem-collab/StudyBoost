--!strict
-- Sound effects and a tiny music box that plays the songs in Config/Sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.Sounds)
local State = require(script.Parent.State)

local Audio = {}

local pools: { [string]: { Sound } } = {}
local turns: { [string]: number } = {}
local song: string? = nil

local function sound(key: string, id: string): Sound
	-- Four of each, taken in turn, so quick repeats overlap instead of cutting off.
	local pool = pools[key]
	if not pool then
		pool = {}
		for i = 1, 4 do
			local s = Instance.new("Sound")
			s.Name = key
			s.SoundId = id
			s.Parent = SoundService
			pool[i] = s
		end
		pools[key] = pool
		turns[key] = 0
	end
	turns[key] = turns[key] % #pool + 1
	return pool[turns[key]]
end

function Audio.play(name: string, pitch: number?)
	local profile = State.profile
	local effect = Config.effects[name]
	if not effect or (profile and not profile.settings.sfx) then
		return
	end
	local s = sound(name, effect.id)
	s.Volume = effect.volume
	s.PlaybackSpeed = effect.speed * (pitch or 1)
	s:Play()
end

function Audio.song(name: string)
	song = name
end

local function note(key: string, semitone: number, config: Config.Song)
	local s = sound(key, Config.ping)
	s.Volume = config.volume
	s.PlaybackSpeed = config.root * 2 ^ (semitone / 12)
	s:Play()
end

function Audio.start()
	task.spawn(function()
		local playing: string? = nil
		local step = 0
		while true do
			local name = song
			local profile = State.profile
			local config = if name then Config.songs[name] else nil
			if not config or not profile or not profile.settings.music then
				playing = nil
				task.wait(0.5)
				continue
			end
			if name ~= playing then
				playing = name
				step = 0
			end
			local lead = tonumber(config.lead[step % #config.lead + 1])
			local bass = tonumber(config.bass[step % #config.bass + 1])
			if lead then
				note("MusicLead", lead, config)
			end
			if bass then
				note("MusicBass", bass, config)
			end
			step += 1
			task.wait(1 / config.speed)
		end
	end)
end

return Audio
