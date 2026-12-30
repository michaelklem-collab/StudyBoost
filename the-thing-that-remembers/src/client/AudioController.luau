--!nonstrict
-- Sound: loops for places, single sounds in space, silence, and spoken lines with Roblox's own voices.
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Ids = require(Shared.SoundIds)
local Speech = require(Shared.Story.Speech)
local U = require(script.Parent.State)
local A = {}
local R = "rbxasset://sounds/"
-- until our own files are uploaded: a sound that comes with Roblox. {file, pitch, volume, seconds to play}
local FALL, SWIM, STEP, BOOM, CLICK, SWITCH, BELL, PING, SLIDE = "action_falling.ogg", "action_swim.ogg", "action_footsteps_plastic.ogg", "impact_explosion_03.ogg", "clickfast.wav", "switch.wav", "bell.ogg", "electronicpingshort.wav", "volume_slider.ogg"
local FALLBACK = {
	drone = { FALL, 0.18, 0.5 }, hum = { FALL, 0.3, 0.16 }, lab = { FALL, 0.42, 0.18 }, rain = { FALL, 1.5, 0.25 }, wind = { FALL, 0.5, 0.35 }, dream = { FALL, 0.24, 0.35 }, chase = { SWIM, 0.5, 0.9 }, menu = { FALL, 0.2, 0.35 }, dawn = { FALL, 0.6, 0.12 }, hiss = { FALL, 2, 0.06 },
	ring = { BELL, 1.6, 0.5, 1.4 }, click = { CLICK, 1, 0.4 }, static = { SLIDE, 0.6, 0.5 }, engine = { SWIM, 0.6, 0.6, 7 }, thunder = { BOOM, 0.28, 1.2 }, bang = { BOOM, 0.6, 0.9, 1.6 }, lift = { SWIM, 0.4, 0.5, 5 },
	tapestop = { FALL, 0.4, 0.5, 0.6 }, rewind = { SLIDE, 2, 0.6 }, door = { SWITCH, 0.5, 0.6 }, creak = { SLIDE, 0.3, 0.8 }, slam = { BOOM, 1.6, 0.5, 0.5 }, slide = { FALL, 0.9, 0.3, 0.8 }, lock = { SWITCH, 0.8, 0.8 }, locked = { CLICK, 0.5, 0.8 },
	power = { SWIM, 0.35, 0.9, 1.6 }, lever = { SWITCH, 0.45, 1 }, lamps = { PING, 0.35, 0.3 }, stone = { FALL, 0.35, 0.8, 1.6 }, pick = { SWITCH, 1.3, 0.4 }, knock = { BOOM, 2.6, 0.7, 0.22 }, step = { STEP, 1.05, 0.5, 0.16 }, steps = { STEP, 0.7, 0.7, 2.4 },
	whisper = { FALL, 2.4, 0.12, 1.4 }, breath = { FALL, 1.2, 0.25, 1.2 }, gone = { FALL, 0.3, 0.6, 0.9 }, plates = { "glassbreak.wav", 1.7, 0.25 }, chatter = { SWIM, 0.8, 0.2, 5 }, radio = { SLIDE, 0.6, 0.4 }, chair = { SLIDE, 0.35, 0.9 }, rail = { STEP, 0.6, 0.6, 13 }, birds = { PING, 2.4, 0.08 },
	page = { SLIDE, 1.8, 0.3 }, near = { FALL, 0.25, 0.7, 2.4 }, warn = { BOOM, 0.25, 1.4 }, heart = { BOOM, 1.1, 0.35, 0.18 }, murmur = { SWIM, 1.4, 0.16, 1.2 }, torch = { CLICK, 1.3, 0.4 }, glitch = { SLIDE, 2.6, 0.5, 0.3 }, solved = { BELL, 0.7, 0.35 }, wrong = { BELL, 0.35, 0.5 }, tick = { CLICK, 1.6, 0.25 },
}
A.NAMES = FALLBACK
local groups = {}
for _, n in { "Music", "World", "Voice" } do
	local g = Instance.new("SoundGroup")
	g.Name = n
	g.Parent = SoundService
	groups[n] = g
end
local muffle = Instance.new("EqualizerSoundEffect")
muffle.HighGain, muffle.MidGain, muffle.LowGain, muffle.Parent = 0, 0, 0, groups.World
local host = Instance.new("Part")
host.Name, host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency, host.Size = "SoundHost", true, false, false, false, 1, Vector3.one * 0.1
host.Parent = workspace

local function configure(s, name, vol, pitch)
	local id, fb = Ids[name], FALLBACK[name] or FALLBACK.click
	local p, v = pitch or 1, vol or 1
	if id then
		s.SoundId = "rbxassetid://" .. id
	else
		s.SoundId = R .. fb[1]
		p *= fb[2]
		v *= fb[3]
	end
	s.PlaybackSpeed, s.Volume = p, v
	local mine = os.clock()
	s:SetAttribute("Began", mine)
	if not id and fb[4] then
		task.delay(fb[4], function()
			if s:GetAttribute("Began") == mine then
				s:Stop()
			end
		end)
	end
end
local pool = {}
function A.play(name: string, at: Vector3?, vol: number?, pitch: number?)
	local s
	for _, q in pool do
		if not q.sound.IsPlaying and q.free < os.clock() and q.flat == (at == nil) then
			s = q
			break
		end
	end
	if not s then
		if #pool > 40 then
			return nil
		end
		local a = Instance.new("Attachment")
		a.Parent = host
		local snd = Instance.new("Sound")
		snd.SoundGroup, snd.RollOffMode, snd.RollOffMinDistance, snd.RollOffMaxDistance = groups.World, Enum.RollOffMode.InverseTapered, 9, 130
		snd.Parent = if at then a else host
		if not at then
			snd.Parent = SoundService
		end
		s = { at = a, sound = snd, flat = at == nil }
		table.insert(pool, s)
	end
	s.free = os.clock() + 0.2
	if at then
		s.at.WorldPosition = at
	end
	configure(s.sound, name, vol, (pitch or 1) * (0.96 + math.random() * 0.08))
	s.sound:Play()
	return s.sound
end

-- loops fade in and out by themselves
local loops = {}
function A.loop(name: string, vol: number, pitch: number?)
	local l = loops[name]
	if not l then
		if vol <= 0 then
			return
		end
		local s = Instance.new("Sound")
		s.Looped, s.SoundGroup, s.Parent = true, if name == "menu" or name == "drone" or name == "chase" or name == "dream" then groups.Music else groups.World, SoundService
		configure(s, name, 1, pitch)
		l = { sound = s, base = s.Volume, now = 0, want = 0 }
		s.Volume = 0
		s:Play()
		loops[name] = l
	end
	l.want = vol
end
function A.place(list: { [string]: number }) -- exactly these loops belong to the place
	for name in loops do
		if not list[name] and name ~= "chase" then
			loops[name].want = 0
		end
	end
	for name, v in list do
		A.loop(name, v)
	end
end
local quiet, muffled = 0, 0
function A.hush(secs: number) -- everything holds its breath
	quiet = math.max(quiet, os.clock() + secs)
end
function A.muffle(v: number)
	muffled = v
end
local hushed = 1
function A.update(dt: number)
	hushed += ((if os.clock() < quiet then 0.04 else 1) - hushed) * math.min(1, dt * 3)
	groups.Music.Volume, groups.World.Volume = U.prefs.music * hushed, U.prefs.sound * (0.35 + 0.65 * hushed)
	muffle.HighGain, muffle.MidGain = -24 * muffled, -10 * muffled
	for name, l in loops do
		l.now += (l.want - l.now) * math.min(1, dt * 1.4)
		l.sound.Volume = l.now * l.base
		if l.want == 0 and l.now < 0.01 then
			l.sound:Destroy()
			loops[name] = nil
		end
	end
end

-- voices ------------------------------------------------------------------------------------------
-- Roblox allows about seven new sentences a minute for one player, so the lines of a chapter are
-- ordered ahead, and one that has not arrived yet is murmured. The subtitles are always there.
local V = { ready = {}, queue = {}, last = -1e9, dead = false, good = false, fails = 0 }
A.V = V
local out, listener
local function wire(a, b)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = a, b, b
end
local function setup()
	if out then
		return true
	end
	local ok = pcall(function()
		out = Instance.new("AudioDeviceOutput")
		out.Name, out.Parent = "Voices", SoundService
		listener = Instance.new("AudioListener")
		listener.Parent = workspace.CurrentCamera
		wire(listener, out)
	end)
	if not ok then
		V.dead = true
	end
	return ok
end
local function key(who, text)
	return who .. "|" .. text
end
local function order(who, text, ch, again)
	local k = key(who, text)
	if V.ready[k] or V.dead or text == "" or string.sub(text, 1, 1) == "(" or not setup() then
		return
	end
	local w = Speech.WHO[who]
	if not w or who == "" then
		return
	end
	local v = { who = who, ch = ch }
	V.ready[k] = v
	V.last = os.clock()
	task.spawn(function()
		local ok = pcall(function()
			local t = Instance.new("AudioTextToSpeech")
			t.Text, t.VoiceId, t.Pitch, t.Speed = string.sub(text, 1, 300), w.id, w.pitch, w.speed
			pcall(function()
				t.AutoLocalize = false
			end)
			t.Parent = SoundService
			v.tts = t
			local st = t:LoadAsync()
			v.loaded = st == Enum.AssetFetchStatus.Success
		end)
		if v.loaded then
			V.good = true
			if V.ready[k] ~= v then -- the chapter is over already
				v.tts:Destroy()
			end
		elseif not ok or not v.loaded then
			if V.ready[k] == v then
				V.ready[k] = nil
			end
			if v.tts then
				v.tts:Destroy()
			end
			V.fails += 1
			if not V.good and V.fails > 6 then
				V.dead = true -- no voices on this device or in this place
			elseif not again then
				table.insert(V.queue, 1, { who, text, ch, true })
			end
		end
	end)
end
function A.name(text: string): string -- it knows the player's name
	return (string.gsub(text, "{name}", U.me.DisplayName))
end
-- in the order they will be needed. ch: the chapter they belong to, 0 = any
function A.prepare(lines, ch: number?)
	for _, l in lines do
		if l[1] ~= "" and Speech.WHO[l[1]] then
			table.insert(V.queue, { l[1], A.name(l[2]), ch })
		end
	end
end
function A.forget(keep: number) -- everything that belongs to another chapter
	V.queue, V.more = {}, nil
	for k, v in V.ready do
		if v.ch ~= keep and v.ch ~= 0 and not v.playing then
			if v.tts and v.loaded then
				v.tts:Destroy()
			end
			V.ready[k] = nil
		end
	end
end
function A.after(fn) -- asked for more lines when all are ordered
	V.more = fn
end
function A.speak(who: string, text: string, at: Vector3?, vol: number?)
	text = A.name(text)
	if who == "" or not U.prefs.voices then
		return
	end
	local v = V.ready[key(who, text)]
	if not (v and v.loaded) then
		A.play("murmur", at, 0.8, if Speech.WHO[who] then 2 ^ (Speech.WHO[who].pitch / 24) else 1)
		local ch
		for i, q in V.queue do -- too late for this one: the next line matters more
			if q[1] == who and q[2] == text then
				ch = q[3]
				table.remove(V.queue, i)
				break
			end
		end
		if not v and ch == nil then -- nobody saw it coming; perhaps it is said again
			table.insert(V.queue, { who, text, 0 })
		end
		return
	end
	v.playing = true
	if v.wire then
		v.wire:Destroy()
		v.wire = nil
	end
	local t = v.tts
	local w = Instance.new("Wire")
	w.SourceInstance = t
	if at then
		if not v.emitter then
			v.at = Instance.new("Attachment")
			v.at.Parent = host
			v.emitter = Instance.new("AudioEmitter")
			v.emitter.Parent = v.at
		end
		v.at.WorldPosition = at
		w.TargetInstance = v.emitter
	else
		w.TargetInstance = out
	end
	w.Parent, v.wire = t, w
	t.Volume = U.prefs.voice * (vol or 1) * (if who == "REMNANT" then 1.4 else 1)
	t.TimePosition = 0
	t:Play()
	task.delay((t.TimeLength or 3) + 1, function()
		v.playing = false
	end)
end
function A.voices() -- orders the next line, not more often than allowed
	if not U.prefs.voices or V.dead or os.clock() - V.last < 9.5 then
		return
	end
	while #V.queue > 0 do
		local q = table.remove(V.queue, 1)
		if not V.ready[key(q[1], q[2])] then
			order(q[1], q[2], q[3], q[4])
			return
		end
	end
	if V.more then
		local fn = V.more
		V.more = nil
		fn()
	end
end
return A
