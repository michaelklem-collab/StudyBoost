--!strict
-- The full list of messages between server and client. The server creates the
-- instances at boot; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

-- Server to client, except Ready and Boop, which go the other way.
local events = {
	"Ready",
	"Boop",
	"Profile",
	"Toast",
	"Discovery",
	"Results",
	"Teleporting",
	"RiftJoined",
	"RiftLeft",
	"RiftState",
	"Critters",
	"CritterGone",
	"Booped",
	"Pickups",
	"PickupTaken",
	"EventWarn",
	"EventStart",
	"EventStop",
	"Challenge",
	"Knock",
	"Bubble",
	"Invite",
	"Islet",
	"Page",
	"TradeAsked",
	"Trade",
	"Show",
	"Race",
}
local unreliable = { "Move" }
-- Client asks, server answers with a Types.Reply.
local requests = {
	"StartRift",
	"JoinRift",
	"Evolve",
	"SetCompanion",
	"SetDisplay",
	"UpgradeIsland",
	"BuyDeco",
	"PlaceDeco",
	"RemoveDeco",
	"SetTheme",
	"BuyCosmetic",
	"EquipCosmetic",
	"ClaimMission",
	"ClaimDaily",
	"CollectJar",
	"Visit",
	"UseBoost",
	"SetSetting",
	"BuyProduct",
	"GoHaven",
	"TakeNote",
	"ClaimStall",
	"SetStall",
	"LeaveStall",
	"TradeAsk",
	"TradeAnswer",
	"TradeOffer",
	"TradeReady",
	"TradeCancel",
	"Travel",
	"Drive",
	"Board",
	"HopOut",
	"StartRace",
	"QuitRace",
	"TakeEcho",
	"TakeFind",
	"GoPlace",
}

function Net.setup()
	local folder = Instance.new("Folder")
	folder.Name = "Net"
	for _, name in events do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in unreliable do
		local remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in requests do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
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
