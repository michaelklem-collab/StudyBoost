--!nonstrict
-- Sounds that ship with Roblox, bent into shape, and a small tune played note by note. Put your
-- own uploads into FILES (for example "rbxassetid://123") to replace any of them.
local SoundService = game:GetService("SoundService")
local State = require(script.Parent.State)
local A = { music = true, sound = true }
local R = "rbxasset://sounds/"
-- name = {file, pitch, volume}
local FILES = {
	click = { R .. "clickfast.wav", 1, 0.45 },
	hover = { R .. "clickfast.wav", 1.8, 0.1 },
	pop = { R .. "electronicpingshort.wav", 1.6, 0.35 },
	coin = { R .. "electronicpingshort.wav", 2.1, 0.4 },
	orb = { R .. "electronicpingshort.wav", 1.9, 0.3 },
	no = { R .. "electronicpingshort.wav", 0.45, 0.4 },
	open = { R .. "action_jump.ogg", 1.5, 0.25 },
	bounce = { R .. "action_jump.ogg", 0.7, 0.8 },
	charge = { R .. "action_falling.ogg", 1.7, 0.5 },
	boom = { R .. "impact_explosion_03.ogg", 1.3, 0.5 },
	travel = { R .. "action_falling.ogg", 2.2, 0.35 },
}
local host = Instance.new("SoundGroup")
host.Name = "Brainrot"
host.Parent = SoundService

function A.play(name: string, pitch: number?, volume: number?)
	local f = FILES[name]
	if not A.sound or not f then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId, s.PlaybackSpeed, s.Volume, s.SoundGroup = f[1], f[2] * (pitch or 1), f[3] * (volume or 1), host
	s.Parent = host
	s:Play()
	task.delay(if name == "charge" or name == "travel" then 1.8 else 3, function()
		s:Destroy()
	end)
end
local SCALE = { 1, 1.125, 1.26, 1.5, 1.682, 2 }
function A.fanfare(steps: number) -- a happy run upwards; more steps for better things
	task.spawn(function()
		for i = 1, steps do
			A.play("pop", 0.6 * SCALE[(i - 1) % 6 + 1] * (if i > 6 then 2 else 1), 1.2)
			task.wait(0.09)
		end
	end)
end

-- the tune: 32 steps of melody over 4 bars of bass; numbers are semitones
local TUNE = { 0, 4, 7, 4, 9, 7, 4, -1, 5, 9, 12, 9, 7, -1, 4, 2, 0, 4, 7, 12, 11, 7, 4, -1, 5, 4, 2, 4, 0, -1, -1, -1 }
local BASS = { 0, 5, 9, 7 }
local function note(semi: number, base: number, volume: number)
	local s = Instance.new("Sound")
	s.SoundId, s.PlaybackSpeed, s.Volume, s.SoundGroup = R .. "electronicpingshort.wav", base * 2 ^ (semi / 12), volume, host
	s.Parent = host
	s:Play()
	task.delay(1, function()
		s:Destroy()
	end)
end
function A.start()
	State.onChange(function(d)
		A.music, A.sound = d.prefs.music, d.prefs.sound
	end)
	task.spawn(function()
		local i = 0
		while true do
			task.wait(0.21)
			if A.music and State.data then
				i = i % 128 + 1
				local k = (i - 1) % 32 + 1
				if TUNE[k] >= 0 and not (i > 64 and i <= 96 and k % 2 == 0) then
					note(TUNE[k], 0.72, 0.045)
				end
				if k % 4 == 1 then
					note(BASS[(k - 1) // 8 + 1] - 12, 0.6, 0.06)
				end
			end
		end
	end)
end

return A
