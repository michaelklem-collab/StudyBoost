--!strict
-- Everything you hear. Sounds in the world are positioned, muffled by walls, and coloured
-- by the room you're in. When the Silent Man is near, all of it goes.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared").Config.Sounds)
local State = require(script.Parent.State)

local Audio = {}

local groups: { [string]: SoundGroup } = {}
local HOME: { [string]: string } = { music = "music", effects = "effects", voice = "voices", scare = "scares" }
local quiet = 1 -- the hush, 0 to 1
local room: any = nil
local seed = Random.new()

local function volumes()
	for name, setting in HOME do
		local group = groups[name]
		local level = State.settings[setting]
		if name ~= "scare" then
			level *= quiet
		end
		TweenService:Create(group, TweenInfo.new(0.5), { Volume = level }):Play()
	end
end

local function blocked(from: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	return Workspace:Raycast(from, to - from, params) ~= nil
end

-- Plays one of the named sounds. With `at` it comes from there; without, from everywhere.
function Audio.play(name: string, at: Vector3?, extra: any?): Sound?
	local info = Sounds.effects[name]
	if not info then
		warn(`[Audio] No sound called {name}`)
		return nil
	end
	local more = extra or {}
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{info.ids[seed:NextInteger(1, #info.ids)]}`
	sound.SoundGroup = groups[more.bus or info.bus or "effects"]
	sound.PlaybackSpeed = (info.speed or 1) * (more.pitch or 1) * seed:NextNumber(0.96, 1.04)
	local volume = info.volume * (more.volume or 1)
	local holder: Instance = SoundService
	if at then
		local point = Instance.new("Attachment")
		point.Position = at -- Terrain sits at the origin
		point.Parent = Workspace.Terrain
		holder = point
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = info.near or 7
		sound.RollOffMaxDistance = more.far or info.far or 100
		local ear = Workspace.CurrentCamera.CFrame.Position
		if (at - ear).Magnitude > 5 and blocked(ear, at) then
			-- On the other side of something.
			local muffle = Instance.new("EqualizerSoundEffect")
			muffle.HighGain = -26
			muffle.MidGain = -9
			muffle.LowGain = 1
			muffle.Parent = sound
			volume *= 0.8
		end
	end
	sound.Volume = volume
	sound.Parent = holder
	sound:Play()
	local function finish()
		if holder:IsA("Attachment") then
			holder:Destroy()
		else
			sound:Destroy()
		end
	end
	sound.Ended:Once(finish)
	if more.length then
		task.delay(more.length, function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(0.4), { Volume = 0 }):Play()
				task.wait(0.45)
				finish()
			end
		end)
	else
		task.delay(40, finish) -- never leave anything behind
	end
	return sound
end

-- A sound that keeps going until told otherwise.
function Audio.loop(name: string, group: string, volume: number, parent: Instance?): Sound
	local info = Sounds.effects[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{info.ids[1]}`
	sound.SoundGroup = groups[group]
	sound.Looped = true
	sound.Volume = volume
	sound.PlaybackSpeed = info.speed or 1
	sound.Parent = parent or SoundService
	sound:Play()
	return sound
end

-- What plays underneath --------------------------------------------------------------------

local bed: { tone: Sound, music: Sound, name: string }? = nil

function Audio.bed(name: string)
	local info = Sounds.beds[name]
	if not info or (bed and bed.name == name) then
		return
	end
	local old = bed
	if old then
		for _, sound in { old.tone, old.music } do
			TweenService:Create(sound, TweenInfo.new(3), { Volume = 0 }):Play()
			task.delay(3.2, function()
				sound:Destroy()
			end)
		end
	end
	local function make(id: number, group: string, volume: number): Sound
		local sound = Instance.new("Sound")
		sound.Name = "Bed"
		sound.SoundId = `rbxassetid://{id}`
		sound.SoundGroup = groups[group]
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		sound:Play()
		TweenService:Create(sound, TweenInfo.new(4), { Volume = volume }):Play()
		return sound
	end
	bed = { tone = make(info.tone, "effects", info.toneVolume), music = make(info.music, "music", info.musicVolume), name = name }
end

function Audio.bedName(): string?
	return if bed then bed.name else nil
end

-- Small things the building does by itself.
local HABITS: { [string]: { string } } = {
	layby = { "groan" },
	yard = { "bang", "groan" },
	entrance = { "drip", "groan", "light_buzz" },
	labs = { "drip", "groan", "bang" },
	tunnels = { "drip", "drip", "drip", "groan", "bang" },
	radio = { "static", "groan", "radio_burst" },
	source = { "drip", "drip", "groan" },
	nightnow = { "groan", "drip", "bang" },
}

local function habits()
	while true do
		task.wait(seed:NextNumber(5, 15))
		local now = bed
		local list = if now then HABITS[now.name] else nil
		if list and quiet > 0.5 and not State.menu then
			local a = seed:NextNumber() * math.pi * 2
			local far = seed:NextNumber(18, 60)
			local at = Workspace.CurrentCamera.CFrame.Position + Vector3.new(math.cos(a) * far, seed:NextNumber(0, 8), math.sin(a) * far)
			Audio.play(list[seed:NextInteger(1, #list)], at, { volume = seed:NextNumber(0.3, 0.8) })
		end
	end
end

-- The room decides the echo.
function Audio.room(reverb: string)
	if room ~= reverb then
		room = reverb
		SoundService.AmbientReverb = (Enum.ReverbType :: any)[reverb]
	end
end

-- All sound stops when he's near. It's the only warning he gives.
function Audio.hush(on: boolean)
	local to = if on then 0.05 else 1
	if quiet ~= to then
		quiet = to
		volumes()
		if on then
			Audio.play("hush", nil, { bus = "scare", volume = 0.7 })
		end
	end
end

-- A heart, louder as something gets closer. 0 is calm.
local heart: Sound? = nil
function Audio.heart(fear: number)
	if fear > 0.02 and not heart then
		heart = Audio.loop("heartbeat", "scare", 0)
	end
	if heart then
		heart.Volume = fear * 0.55
		heart.PlaybackSpeed = 0.9 + fear * 0.45
		if fear <= 0.02 then
			heart:Destroy()
			heart = nil
		end
	end
end

function Audio.start()
	for name in HOME do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = 0
		group.Parent = SoundService
		groups[name] = group
	end
	volumes()
	State.changed:connect(function(what: string)
		if what == "settings" then
			volumes()
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("Hush"):Connect(function()
		Audio.hush(player:GetAttribute("Hush") == true)
	end)
	task.spawn(habits)
	-- The ones that mustn't arrive late.
	task.spawn(function()
		local list = {}
		for _, name in { "scream_watcher", "scream_crawler", "scream_mimic", "scream_silent", "scream_friend", "sting", "sting_soft", "boom", "hush", "breath_close" } do
			for _, id in Sounds.effects[name].ids do
				local sound = Instance.new("Sound")
				sound.SoundId = `rbxassetid://{id}`
				table.insert(list, sound)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

return Audio
