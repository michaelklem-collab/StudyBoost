--!strict
-- The full list of messages between server and client. The server creates them at boot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local events = {
	"Ready", -- client: my listeners are up
	"Torch", -- client: my torch is on or off
	"Unhide", -- client: I want out of this locker
	"Profile",
	"Crews",
	"Run",
	"Objective",
	"Say",
	"Sound",
	"Scare",
	"Taken",
	"Evidence",
	"Open",
	"Fade",
	"Hidden",
	"Toast",
	"Result",
	"Ending",
	"Prank", -- somebody in your crew has done this to you
	"Shot",
	"Fire", -- client: I pulled the trigger
}
local unreliable = { "Look" }
local requests = {
	"Start",
	"JoinCrew",
	"LeaveCrew",
	"LeaveRun",
	"Answer",
	"SetSetting",
	"Equip",
	"Board",
	"Buy",
	"Scream",
	"Draw",
}

function Net.setup()
	local folder = Instance.new("Folder")
	folder.Name = "Net"
	for class, names in { RemoteEvent = events, UnreliableRemoteEvent = unreliable, RemoteFunction = requests } :: { [string]: { string } } do
		for _, name in names do
			local remote = Instance.new(class :: any)
			remote.Name = name
			remote.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
end

local function find(name: string): Instance
	local folder = ReplicatedStorage:WaitForChild("Net")
	local remote = if RunService:IsServer() then folder:FindFirstChild(name) else folder:WaitForChild(name)
	assert(remote, `No remote named {name}`)
	return remote
end

function Net.event(name: string): RemoteEvent
	return find(name) :: RemoteEvent
end

function Net.unreliable(name: string): UnreliableRemoteEvent
	return find(name) :: UnreliableRemoteEvent
end

function Net.request(name: string): RemoteFunction
	return find(name) :: RemoteFunction
end

return Net
