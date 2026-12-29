--!nonstrict
-- What a called-in strike looks and sounds like: jets on their bombing run, the gunship on its
-- circle, the whistle of heavy shells. The damage itself is the server's business.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local Streaks = require(Shared.Defs.Streaks)
local Dummy = require(script.Parent.Dummy)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local S = {}
local me = Players.LocalPlayer
local FLIER = { Volk = { jet = "Su-25", heli = "Mi-28" }, Sokol = { jet = "A-10C", heli = "AH-64D" } }
S.FLIER = FLIER
local acts = {} -- {machine, path(t) -> CFrame, from, till}

local function machine(id: string, side: string, at: CFrame)
	local m = Dummy(id, side, at, { Airborne = true })
	m.view.pose.throttle, m.view.gear = 0.9, 0
	return m
end

-- t0: server time of the call
function S.call(id: string, name: string, side: string, at: Vector3?, dir: Vector3, t0: number)
	local d = Streaks.BY[id]
	local mine = side == me:GetAttribute("Side")
	local late = math.max(0, workspace:GetServerTimeNow() - t0)
	local start = os.clock() - late
	Hud.say(if mine then "COMMAND" else "WARNING", if id == "Recon" then (if mine then name .. " called a recon sweep. Enemy positions are on your screen." else "The enemy can see where we are.") elseif mine then name .. " called " .. (if id == "Gunship" then "a gunship" elseif id == "Barrage" then "an artillery barrage" else "an airstrike") .. ". Stay away from the mark." else "Enemy " .. string.lower(d.name) .. " on the way. Take cover!")
	if not at then
		Audio.ui("rwr_search", 0.6, 1.2)
		return
	end
	table.insert(Hud.strikes, { pos = at, name = d.name, side = side, till = os.clock() + (if id == "Gunship" then 5 elseif id == "Barrage" then 14 else 5) })
	Audio.ui("stall", if mine then 0.25 else 0.55, 0.8)
	if id == "Airstrike" then
		for i = -1, 1, 2 do
			-- over the target 3.9 s after the call, 150 studs up, 260 studs a second
			local off = dir:Cross(Vector3.yAxis) * i * 34 - dir * (i + 1) * 40
			local function path(t: number): CFrame
				local along = (t - 3.9) * 260
				local climb = math.max(0, t - 4.6)
				local p = at + off + dir * along + Vector3.new(0, 150 + climb * climb * 26, 0)
				return CFrame.lookAt(p, p + dir + Vector3.new(0, math.min(climb * 0.2, 0.7), 0)) * CFrame.Angles(0, 0, math.min(climb, 1) * 0.5 * i)
			end
			table.insert(acts, { machine = machine(FLIER[side].jet, side, path(late)), path = path, from = start, till = start + 10 })
		end
		task.delay(math.max(0, 2.6 - late), Audio.at, "flyby", at + Vector3.new(0, 120, 0), 2, 0.8, 4000)
		task.delay(math.max(0, 2.9 - late), Audio.at, "missile", at + Vector3.new(0, 60, 0), 1, 0.5, 1500)
	elseif id == "Gunship" then
		local function path(t: number): CFrame
			return Streaks.orbit(at, t)
		end
		table.insert(acts, { machine = machine(FLIER[side].heli, side, path(late)), path = path, from = start, till = start + d.time, side = side, ship = true })
	elseif id == "Barrage" then
		for i = 1, 10 do
			task.delay(math.max(0, 1.6 + i * 1.2 - late), function()
				local a = math.random() * math.pi * 2
				Audio.at("missile", at + Vector3.new(math.cos(a) * 60, 40, math.sin(a) * 60), 0.9, 0.42 + math.random() * 0.1, 1400)
			end)
		end
		task.delay(math.max(0, 0.6 - late), Audio.at, "explosion_far", at + dir * -900, 1.2, 0.8, 5000)
	end
end

-- a gunship was shot out of the sky: it falls, turning, and blows up on the ground
function S.down(side: string, pos: Vector3, vel: Vector3)
	Fx.explosion(pos, 22, "vehicle")
	Audio.explosion(pos, 26)
	for _, a in acts do
		if a.ship and a.side == side and not a.falling then
			a.falling = true
			local t0, from = os.clock() - a.from, a.machine.core.CFrame
			local rays = RaycastParams.new()
			rays.FilterDescendantsInstances = { a.machine.model }
			local hit = workspace:Raycast(pos + vel * 3, Vector3.new(0, -900, 0), rays)
			local floor = if hit then hit.Position.Y else pos.Y - 200
			local fall = math.sqrt(math.max(pos.Y - floor, 1) / 24)
			a.path = function(t: number)
				local k = t - t0
				return CFrame.new(pos + vel * k - Vector3.new(0, 24 * k * k, 0)) * from.Rotation * CFrame.Angles(k * 0.3, k * 3.6, k * 0.5)
			end
			a.till = a.from + t0 + fall
			a.boom = true
		end
	end
	Hud.say("COMMAND", if side == me:GetAttribute("Side") then "Our gunship is down." else "Enemy gunship shot down.")
end

function S.clear()
	for _, a in acts do
		a.machine.destroy()
	end
	table.clear(acts)
	table.clear(Hud.strikes)
end

function S.update()
	for i = #acts, 1, -1 do
		local a = acts[i]
		if os.clock() > a.till then
			if a.boom then
				local p = a.machine.core.Position
				Fx.explosion(p, 40, "vehicle")
				Audio.explosion(p, 40)
			end
			a.machine.destroy()
			table.remove(acts, i)
		else
			a.machine.core.CFrame = a.path(os.clock() - a.from)
			a.machine.view.pose.rpm = 1
		end
	end
end
return S
