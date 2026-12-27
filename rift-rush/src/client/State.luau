--!strict
-- The client's copy of the player's profile, and the way to ask the server for things.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Shop = require(Shared.Config.Shop)
local Signal = require(Shared.Lib.Signal)
local Daily = require(Shared.Lib.Daily)
local Formulas = require(Shared.Lib.Formulas)

local State = {}

State.profile = nil :: Types.Profile?
State.changed = Signal.new() :: Signal.Signal<{ [string]: any }>
State.toast = Signal.new() :: Signal.Signal<string, string>
-- What the rift said when we joined it; nil at home.
State.rift = nil :: any
State.riftChanged = Signal.new() :: Signal.Signal<any>

function State.start()
	-- The server finds out which Robux products exist and publishes their ids.
	for product in Shop.products do
		local name = `Product_{product}`
		local function read()
			Shop.products[product] = (ReplicatedStorage:GetAttribute(name) :: number?) or Shop.products[product]
		end
		read()
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(read)
	end
	Net.event("Profile").OnClientEvent:Connect(function(changes: { [string]: any })
		if not State.profile then
			if changes.v == nil then
				return -- a partial update from before we were ready
			end
			State.profile = changes :: any
		else
			for key, value in changes do
				(State.profile :: any)[key] = value
			end
		end
		State.changed:fire(changes)
	end)
	Net.event("Toast").OnClientEvent:Connect(function(text: string, kind: string)
		State.toast:fire(text, kind)
	end)
end

-- Runs now if the profile is here, and again whenever one of `keys` changes.
function State.watch(keys: { string }, fn: (Types.Profile) -> ()): () -> ()
	if State.profile then
		fn(State.profile)
	end
	return State.changed:connect(function(changes)
		for _, key in keys do
			if changes[key] ~= nil then
				fn(State.profile :: Types.Profile)
				return
			end
		end
	end)
end

-- Asks the server. Shows the reason if it says no.
function State.ask(name: string, ...: any): (boolean, any)
	local args = table.pack(...)
	local ok, reply = pcall(function(): Types.Reply
		return Net.request(name):InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok or type(reply) ~= "table" then
		State.toast:fire("Couldn't reach the server. Try again.", "bad")
		return false, nil
	end
	if not reply.ok then
		State.toast:fire(reply.err or "That didn't work", "bad")
	end
	return reply.ok, reply.data
end

function State.today(): Daily.Day
	return Daily.of(Formulas.day(workspace:GetServerTimeNow()))
end

return State
