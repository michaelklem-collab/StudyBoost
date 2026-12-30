--!strict
-- Who speaks, and with which of Roblox's own voices. pitch in half tones, speed 0.5 to 2.
local S = {}
export type Voice = { name: string, id: string, pitch: number, speed: number, color: number }
S.WHO = {
	VOSS = { name = "DR. ELIAS VOSS", id = "1", pitch = -3, speed = 0.88, color = 0xd7c9a0 },
	HALE = { name = "DR. MIRIAM HALE", id = "2", pitch = -1, speed = 0.9, color = 0xa9cfc4 },
	REED = { name = "JONAS REED", id = "3", pitch = -4, speed = 0.9, color = 0xc9b08a },
	NOAH = { name = "NOAH KELLER", id = "7", pitch = 1, speed = 0.78, color = 0xb7c4d8 },
	YOU = { name = "YOU", id = "5", pitch = 0, speed = 0.95, color = 0xe8e4d8 },
	SELF = { name = "YOUR VOICE", id = "5", pitch = -2, speed = 0.72, color = 0x9c9a92 },
	VOICE = { name = "VOICE", id = "10", pitch = -3, speed = 0.8, color = 0x9aa09c },
	PA = { name = "ANNOUNCEMENT", id = "9", pitch = 0, speed = 0.9, color = 0xc9a24a },
	TECH = { name = "SCIENTIST", id = "3", pitch = 2, speed = 1, color = 0xbfc4bd },
	WOMAN = { name = "WOMAN", id = "8", pitch = 0, speed = 0.85, color = 0xd8b7a8 },
	CHILD = { name = "CHILD", id = "4", pitch = 7, speed = 0.9, color = 0xd8d1a8 },
	REMNANT = { name = "", id = "11", pitch = -9, speed = 0.62, color = 0x8a2f24 },
} :: { [string]: Voice }
-- how long a line stands on the screen
function S.time(text: string): number
	return math.clamp(1.1 + #text / 13, 1.6, 14)
end
function S.length(lines: { any }): number
	local t = 0
	for _, l in lines do
		t += S.time(l[2]) + 0.35
	end
	return t
end
return S
