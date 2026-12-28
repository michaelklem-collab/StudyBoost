--!strict
-- What this client knows, and a way to hear when it changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Lib.Signal)

local State = {}

State.profile = nil :: any
State.settings = {
	music = 0.7,
	effects = 0.8,
	voices = 0.9,
	scares = 0.8,
	intensity = 2,
	flashes = true,
	subtitles = 2,
	quality = 0,
	look = 0.5,
	gamma = 0.5,
	shake = true,
	bob = true,
	pranks = true,
} :: { [string]: any }
State.run = nil :: any -- what the server said when the chapter began
State.crews = {} :: { any }
State.menu = true
State.panel = nil :: string? -- a panel that needs the cursor
State.hidden = nil :: CFrame?
State.held = false -- a scene or a scare has the camera
State.torch = false
State.scene = nil :: boolean? -- an ending is playing
State.changed = Signal.new() :: any -- fires with the name of what changed

function State.set(name: string, value: any)
	(State :: any)[name] = value
	State.changed:fire(name)
end

-- Whether the player can walk about.
function State.free(): boolean
	return not State.menu and State.panel == nil and State.hidden == nil and not State.held
end

function State.setting(name: string, value: any)
	State.settings[name] = value
	State.changed:fire("settings")
	task.spawn(function()
		Net.request("SetSetting"):InvokeServer(name, value)
	end)
end

function State.start()
	Net.event("Profile").OnClientEvent:Connect(function(changes)
		if not State.profile then
			State.profile = {}
		end
		for key, value in changes do
			State.profile[key] = value
		end
		if changes.settings then
			for key, value in changes.settings do
				State.settings[key] = value
			end
			State.changed:fire("settings")
		end
		State.changed:fire("profile")
	end)
	Net.event("Crews").OnClientEvent:Connect(function(list)
		State.set("crews", list)
	end)
end

-- 1 low, 2 medium, 3 high.
function State.quality(): number
	if State.settings.quality > 0 then
		return State.settings.quality
	end
	local input = game:GetService("UserInputService")
	return if input.TouchEnabled and not input.MouseEnabled then 1 else 2
end

return State
