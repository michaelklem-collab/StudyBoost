--!strict
-- The first minute. No dialogue boxes: one short hint at a time, and a pointer.
--   0s  your Blobble bounces up and wants a boop
--  10s  the portal wakes with a silhouette inside
--  20s  you jump in and make a rare friend
--  35s  the floor turns to slime
--  45s  you escape, and your friend moves in

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Islands = require(Shared.Config.Islands)
local Folk = require(script.Parent.World.Folk)
local Fx = require(script.Parent.World.Fx)
local EventFx = require(script.Parent.World.EventFx)
local Movement = require(script.Parent.World.Movement)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Ui.Hud)
local Kit = require(script.Parent.Ui.Kit)

local Tutorial = {}

local PINK, MINT = Kit.color.pink, Kit.color.mint
local step = "idle"
local since = 0
local caught = false
local gate: any = nil
local mystery: Instance? = nil
Tutorial.portalOpen = false

local function active(): boolean
	return State.profile ~= nil and State.profile.tutorial == 0
end

local function enter(name: string)
	step = name
	since = os.clock()
end

function Tutorial.portalAt(): Vector3?
	local island = Folk.myIsland()
	local center = if island then island:GetAttribute("Center") :: CFrame? else nil
	return if center then (center * CFrame.new(Islands.spots.portal)).Position else nil
end

local function openPortal()
	local at = Tutorial.portalAt()
	if not at then
		return
	end
	Tutorial.portalOpen = true
	Fx.shake(3)
	Fx.burst(at + Vector3.new(0, 5, 0), MINT, 50, 40)
	Audio.play("rumble", 1.4)
	-- The shape of something rare, just visible.
	local anchor = Fx.part(Vector3.one, CFrame.new(at + Vector3.new(0, 5, 0)), MINT)
	anchor.Transparency = 1
	Kit.new("BillboardGui", { Size = UDim2.fromScale(8, 8), AlwaysOnTop = false, MaxDistance = 150, StudsOffset = Vector3.new(0, 0, 2), Parent = anchor }, {
		Kit.creature("moonmoth", { silhouette = true }, { Size = UDim2.fromScale(1, 1) }),
	})
	mystery = anchor
	Hud.shout("WHAT'S THAT?!", "Something rare is in there", MINT, 2.5)
	enter("portal")
end

-- Called when the player boops at home.
function Tutorial.booped()
	if active() and step == "boop" then
		openPortal()
	end
end

function Tutorial.step()
	if not active() then
		if step ~= "idle" then
			step = "idle"
			Hud.hint(nil)
			Hud.pointer = nil
		end
		return
	end
	local elapsed = os.clock() - since
	if State.rift then
		if mystery then
			mystery:Destroy()
			mystery = nil
		end
		if not caught then
			Hud.hint("Boop it! Keep booping!")
			Hud.pointer = { at = Tutorial.target or State.rift.origin, text = "???", color = PINK }
		elseif gate and gate.gateOpen then
			Hud.hint("Now run for the portal!")
			Hud.pointer = { at = gate.gate + Vector3.new(0, 15, 0), text = "ESCAPE", color = MINT }
		else
			Hud.hint("Grab the coins!")
			Hud.pointer = nil
		end
		return
	end
	if step == "idle" then
		local companion = Folk.mine()
		if companion and Movement.root() then
			caught = false
			enter("boop")
			companion.pop = 1
			Fx.say(companion.pos + Vector3.new(0, 4, 0), "BLORP!!", Color3.new(1, 1, 1), 34)
			Audio.play("boop")
		end
	elseif step == "boop" then
		local companion = Folk.mine()
		Hud.hint("Say hi! Press BOOP")
		if companion then
			Hud.pointer = { at = companion.pos + Vector3.new(0, 5, 0), text = "BLOBBLE", color = PINK }
		end
		if elapsed > 9 then
			openPortal()
		end
	elseif step == "portal" then
		local at = Tutorial.portalAt()
		Hud.hint("Jump in!")
		if at then
			Hud.pointer = { at = at + Vector3.new(0, 12, 0), text = "JUMP IN", color = MINT }
		end
	end
end

Tutorial.target = nil :: Vector3?

function Tutorial.start()
	Net.event("CritterGone").OnClientEvent:Connect(function(_id: number, reason: string)
		if active() and reason == "caught" then
			caught = true
		end
	end)
	Net.event("RiftState").OnClientEvent:Connect(function(state: any)
		gate = state
	end)
	EventFx.began:connect(function()
		if active() then
			Hud.hint(nil)
		end
	end)
end

return Tutorial
