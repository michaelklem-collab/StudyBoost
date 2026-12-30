--!nonstrict
-- STEEL HORIZON client entry point: wires the network to the presentation and runs the frame.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
ReplicatedFirst:RemoveDefaultLoadingScreen()
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Gear = require(Shared.Defs.Gear)
local match = ReplicatedStorage:WaitForChild("Match")
local C = script.Parent
local Menu = require(C:WaitForChild("Menu"))
local Settings = require(C.Settings)
local Controls = require(C.Controls)
local Camera = require(C.CameraRig)
local View = require(C.View)
local ViewFx = require(C.ViewFx)
local Fx = require(C.Fx)
local Audio = require(C.Audio)
local Sky = require(C.Sky)
local Scenery = require(C.Scenery)
local Pilot = require(C.Pilot)
local Soldier = require(C.Soldier)
local Hud = require(C.Hud)
local Cockpit = require(C.Cockpit)
local Showroom = require(C.Showroom)
local Wallet = require(C.Wallet)
local LobbyHall = require(C.LobbyHall)
local Factory = require(C.Factory)
local TacMap = require(C.TacMap)
local Touch = require(C.Touch)
local Armory = require(C.Armory)
local Victory = require(C.Victory)
local Fallen = require(C.Fallen)
local Finish = require(C.Finish)
local Career = require(C.Career)
local Strikes = require(C.Strikes)
local Builds = require(C.Builds)
local Music = require(C.Music)
local me = Players.LocalPlayer

for _, t in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu } do
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, false)
end

View.onStrip = ViewFx.stop

-- vehicles in and out of the world ----------------------------------------------------------
local byModel = {}
local function added(model)
	if byModel[model] or not model:IsDescendantOf(workspace) then
		return
	end
	byModel[model] = true
	for _ = 1, 100 do
		if model.PrimaryPart or not model.Parent then
			break
		end
		task.wait(0.1)
	end
	if model.PrimaryPart and model.Parent and byModel[model] then
		byModel[model] = View.new(model) or true
	end
end
local function removed(model)
	local v = byModel[model]
	byModel[model] = nil
	if type(v) == "table" then
		if Pilot.view == v then
			Pilot.stop()
		end
		ViewFx.stop(v)
		v:destroy()
	end
end
for _, m in CollectionService:GetTagged("Vehicle") do
	task.spawn(added, m)
end
CollectionService:GetInstanceAddedSignal("Vehicle"):Connect(added)
CollectionService:GetInstanceRemovedSignal("Vehicle"):Connect(removed)

-- theatre ------------------------------------------------------------------------------------
local loaded = nil
local function theatre()
	local id = match:GetAttribute("Map")
	if id and (loaded ~= id or match:GetAttribute("Phase") == "Loading") then
		loaded = id
		Fx.clear()
		Scenery.load(id)
		Pilot.world = Scenery.world
		View.sea = Scenery.world.sea
		Showroom.load(Scenery.world)
		TacMap.load(Scenery.world)
		Strikes.clear()
		Victory.stop()
		Victory.spawns, Victory.world = Showroom.spawns(), Scenery.world
		Fallen.clear()
	end
end
theatre()
match:GetAttributeChangedSignal("Phase"):Connect(theatre)
match:GetAttributeChangedSignal("Map"):Connect(theatre)
Net.Action:FireServer("Sync")

-- events ----------------------------------------------------------------------------------------
local on = {}
function on.Collapse(pos, floors)
	Fx.explosion(pos, 26 + floors * 4, "collapse")
	Audio.at("explosion_far", pos, 1.4, 0.7, 2600)
	Fx.shake(pos, 1.4)
end
function on.Fell(list)
	Scenery.fell(list)
end
function on.Felled(ids)
	Scenery.felled(ids)
end
-- the vehicle is lost but still falling or rolling, crew aboard
function on.Down(id, pos)
	local v = View.byId(id)
	Fx.explosion(pos, 9, "vehicle")
	Audio.explosion(pos, 12)
	if v then
		v:shed()
		if v.own then
			Fx.shake(nil, 0.9)
		end
	end
end
function on.Destroyed(id, pos, class, how)
	local v = View.byId(id)
	local quiet = how == "Crew" or how == "Sunk" -- knocked out, not blown up
	if quiet then
		Fx.burst("metal", CFrame.new(pos), 1.4, 1)
	else
		Fx.explosion(pos, if class == "car" then 16 elseif class == "jet" or class == "heli" then 24 elseif how == "Ammunition" then 34 else 24, "vehicle")
		Audio.explosion(pos, if how == "Ammunition" then 34 else 26)
	end
	if v then
		v.how, v.sunk = how, how == "Sunk"
		for _ = 1, if quiet then 0 else math.random(2, 4) do
			v:shed()
		end
		if how == "Breakup" and class == "jet" then
			v:snap(v:section(if math.random() < 0.5 then "wingL" else "wingR"), v.cf.UpVector * 20)
			v:snap(v:section("tail"), v.cf.LookVector * -20)
		elseif how == "Ammunition" and v.d.turret and class ~= "car" and not v.d.boat then
			v.popped = os.clock() -- the turret goes up like a cork
		end
		v:scorch()
	end
end
local function paint(v): Color3
	local s = Factory.scheme(v.type, v.coat)
	local c = s and s.base
	return if c then Color3.fromRGB(c[1], c[2], c[3]) else Color3.fromRGB(96, 100, 96)
end
function on.Crash(id, pos, dv)
	local v = View.byId(id)
	if not v then
		return
	end
	Fx.crash(pos, dv, paint(v), v.vel)
	local side = if v.cf:PointToObjectSpace(pos).X > 0 then 1 else -1
	if dv > 34 and math.random() < 0.75 then
		v:shed(if math.random() < 0.7 then side else nil)
	end
	if dv > 60 then
		v:shed()
	end
	if v.own then
		Fx.shake(nil, math.min(dv / 70, 1))
	end
end
function on.Ram(id, n)
	local v = View.byId(id)
	if v then
		local size = v.template.bounds and -v.template.bounds.z0 * 3 or 10
		local nose = v.cf:PointToWorldSpace(Vector3.new(0, 1, -size))
		Fx.burst("concrete", Fx.facing(nose, v.cf.LookVector), 1, 2 + n * 2)
		Audio.at("explosion", nose, 0.35 + math.min(n, 3) * 0.15, 1.5, 900)
		if v.own then
			Fx.shake(nil, math.min(0.25 + n * 0.2, 0.8))
		end
	end
end
on.Shove = Pilot.shove
function on.Explosion(pos, radius, kind)
	Fx.explosion(pos, radius, kind)
	Audio.explosion(pos, radius)
end
function on.Missile(id, wi, pos, vel, _, target)
	local w = Fx.weapon(wi)
	Fx.missile(id, w, pos, vel, target)
	Audio.gun("missile", pos, 1.1)
end
function on.MissileEnd(id)
	Fx.missileEnd(id)
end
function on.Flares(id)
	local v = View.byId(id)
	if v then
		Fx.flares(v.cf, v.vel)
		Audio.at("rifle", v.pos, 0.6, 0.6, 700)
	end
end
on.Built = Builds.built
on.Swing, on.Reward, on.Level = Soldier.swing, Hud.reward, Hud.level
on.Strike, on.GunshipDown = Strikes.call, Strikes.down
function on.Gear(key)
	Menu.notice(Gear.ITEMS[key].name .. " is yours!")
	Audio.ui("rwr_lock", 0.5, 1.2)
end
function on.Upgraded()
	Menu.notice("Upgrade fitted.")
	Audio.ui("cannon125", 0.3, 2.2)
end
function on.Clang(pos, metal)
	Fx.burst(if metal then "metal" else "concrete", Fx.facing(pos), 1, 1)
	Audio.at(if metal then "glass" else "cannon125", pos, if metal then 0.35 else 0.25, if metal then 1.9 else 2.6, 200)
end
function on.SmokeCloud(pos)
	Fx.smokeCloud(pos)
end
function on.SmokeScreen(id)
	local v = View.byId(id)
	if v then
		Fx.smokeScreen(v.cf)
		Audio.at("missile", v.pos, 0.5, 1.6, 600)
	end
end
function on.Eject(id)
	local v = View.byId(id)
	if v then
		v:hide("canopy", true)
		v:hide("pilot", true)
		Fx.burst("muzzle", v.cf, 1.6, 2)
		Audio.at("missile", v.pos, 1, 1.4, 900)
	end
end
on.Launch, on.Hurt, on.Hit, on.Kill, on.Points, on.Toast, on.Radio = Hud.launch, Hud.hurt, Hud.hit, Hud.kill, Hud.points, Hud.toast, Hud.radio
function on.Kill(killer, kteam, victim, ...)
	Hud.kill(killer, kteam, victim, ...)
	if killer == me.DisplayName and kteam == me:GetAttribute("Side") and victim ~= killer then
		Fallen.got(victim)
	end
end
on.Death, on.Leg, on.Summary = Fallen.death, Hud.leg, Menu.summary
on.Finish, on.Feat, on.Boards = Finish.play, Career.reached, Career.boards
function on.Back(pos, side, id)
	Finish.spawn(pos, side)
	if id == me.UserId then
		Audio.ui("spawn", 0.5, 1)
	else
		Audio.at("spawn", pos, 0.4, 1.1, 120)
	end
end
function on.Captured(pos, side)
	Finish.capture(pos, side)
	Audio.at("capture", pos, 0.9, if side == me:GetAttribute("Side") then 1 else 0.7, 700)
end
function on.Toast(s)
	Hud.toast(s)
	Menu.notice(s)
end
-- settings and buttons come with the profile, and go back to it when they are changed
local loadedPrefs, sentPrefs, prefsAt = false, "", nil :: number?
local function prefs(): ({ [string]: any }, string)
	local all, flat = Settings.prefs(), {}
	for k, v in Controls.prefs() do
		all[k] = v
	end
	if Settings.get("auto") then
		all["set.quality"] = nil -- the governor's choice, not the player's
	end
	for k, v in all do
		table.insert(flat, k .. "=" .. tostring(v))
	end
	table.sort(flat)
	return all, table.concat(flat, ";")
end
local function changed()
	if loadedPrefs then
		prefsAt = os.clock() + 1.5
	end
end
Settings.onChange(changed)
Menu.changed = changed
function on.Profile(p)
	Wallet.set(p)
	if p.ready and not loadedPrefs then
		Settings.load(p.prefs or {})
		Controls.load(p.prefs or {})
		loadedPrefs = true
		_, sentPrefs = prefs()
	end
end
on.Unlocked = Menu.unlocked
on.Recoil = Pilot.recoil
Net.Event.OnClientEvent:Connect(function(op, ...)
	local f = on[op]
	if f then
		f(...)
	end
end)

local shots = {}
function shots.Debris(list)
	Fx.debris(list)
end
function shots.Shots(list)
	for _, s in list do
		if s[5] ~= me.UserId then
			local quiet = s[1] < 0 -- a suppressor: no flash, and only heard close by
			local w = Fx.weapon(math.abs(s[1]))
			local v = View.byId(s[2])
			if not quiet then
				Hud.heard(s[3], s[6])
			end
			Fx.tracer(w, s[3], s[4], if v then { v.model } else {})
			if quiet then
				Audio.at("click", s[3], 0.5, 0.8, 110)
				continue
			end
			Fx.fire(w, s[3], s[4].Unit)
			if not v or os.clock() - (v.shotAt or 0) > 0.09 or w.rpm < 200 then
				if v then
					v.shotAt = os.clock()
				end
				Audio.gun(w.sound, s[3], if (w.size or 0) >= 0.8 then 1.6 else 0.8)
			end
		end
	end
end
function shots.Impacts(list)
	for _, i in list do
		Fx.impact(i[1], i[2], i[3], i[4])
		Audio.impact(i[3], i[1], i[4])
	end
end
Net.Shots.OnClientEvent:Connect(function(op, list)
	if shots[op] then
		shots[op](list)
	end
end)
Net.Pose.OnClientEvent:Connect(View.readPoses)
Net.Missiles.OnClientEvent:Connect(Fx.missileSnapshot)

on.Broken, on.Crit = Hud.broken, Hud.crit
for _, name in { "Exit", "Seat" } do
	Controls.on(name, function(down)
		if down and Controls.enabled and Pilot.view and (name == "Exit" or not Pilot.view.dead) then
			Net.Action:FireServer(name)
		end
	end)
end

Controls.on("Enter", function(down)
	if down and Controls.enabled and Pilot.canStep() then
		Net.Action:FireServer("Exit")
	end
end)

-- frame ----------------------------------------------------------------------------------------------
RunService.PreSimulation:Connect(function(dt)
	Pilot.pre(math.min(dt, 0.05))
end)

local lostAt, lostPos, lostYaw = -100, nil, 0
local wasSeat, slowAt, wasLobby = nil, 0, false
local endTune = false
local staying = false -- the server knows that he is still choosing his weapons
local function frame(dt: number)
	if match:GetAttribute("Phase") == "Live" and Factory.pending() == 0 then
		Settings.sample(dt)
	end
	dt = math.min(dt, 0.1)
	-- who are we right now?
	local id, seat = me:GetAttribute("Vehicle"), me:GetAttribute("Seat")
	if id then
		if Pilot.view and (Pilot.view.id ~= id or wasSeat ~= seat) then
			Pilot.stop()
		end
		if not Pilot.view then
			local v = View.byId(id)
			if v and v.ready and v.root and v.root.Parent and Pilot.world then
				wasSeat = seat
				Showroom.hide()
				Soldier.stop()
				Pilot.start(v, seat or 1, Pilot.world)
			end
		end
	elseif Pilot.view then
		-- after riding a vehicle to its end only a short pause is needed
		lostAt, lostPos, lostYaw = os.clock() - 2.8, Pilot.view.pos, 0
		Pilot.stop()
	end
	local mode
	local phase = match:GetAttribute("Phase")
	if Armory.isOpen() then
		mode = "armory"
		Showroom.hide()
	elseif me:GetAttribute("Lobby") then
		mode = "lobby"
		Showroom.hide()
	elseif (phase == "End" or phase == "Vote") and Victory.on() then
		mode = "victory"
		Showroom.hide()
	elseif Pilot.view then
		mode = "vehicle"
	elseif Soldier.active() then
		mode = "foot"
		Showroom.hide()
	elseif Scenery.world and Scenery.world.voxel then -- block maps: straight back into it, unless he wants to look at his kit
		mode = if Fallen.choosing and phase == "Live" and not me:GetAttribute("Out") then "menu" else "limbo"
	elseif not me:GetAttribute("Alive") and os.clock() - lostAt > 4.2 then
		mode = "menu"
	else
		mode = "limbo"
	end
	local live = phase == "Live"
	if mode == "foot" or me:GetAttribute("Lobby") or not live then
		Fallen.choosing = false
	end
	local stay = me:GetAttribute("Alive") ~= true and (Fallen.choosing or Menu.modal ~= nil or mode == "armory")
	if stay ~= staying then
		staying = stay
		Net.Action:FireServer("Stay", stay)
	end
	Controls.enabled = live and Menu.modal == nil and (mode == "vehicle" or mode == "foot")
	Controls.poll(dt)
	if mode ~= "lobby" then -- there Roblox's own camera steers the mouse
		UserInputService.MouseBehavior = if Controls.enabled and not Settings.touch then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	end
	UserInputService.MouseIconEnabled = not Controls.enabled

	local inLobby = me:GetAttribute("Lobby") == true
	LobbyHall.update(dt, inLobby, mode == "armory")
	Sky.inside = mode == "lobby" or mode == "armory"
	if inLobby then
		Audio.inside, wasLobby = 1, true
		lostAt, lostPos = -100, nil
		Soldier.stop()
	elseif wasLobby then
		Audio.inside, wasLobby = 0, false
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	View.updateAll(dt, cam)
	if mode == "armory" then
		Armory.render(dt)
	elseif mode == "victory" then
		Soldier.stop()
		Victory.render(dt)
	elseif mode == "vehicle" then
		Pilot.render(dt)
	elseif mode == "foot" then
		lostPos = me.Character.PrimaryPart.Position
		lostAt = os.clock()
		Soldier.render(dt)
	elseif mode == "menu" then
		Soldier.stop()
		Showroom.render(dt)
	elseif mode ~= "lobby" then
		Soldier.stop()
		if me:GetAttribute("Out") and Fallen.watch(dt) then
			lostPos = nil
		elseif lostPos then -- stay with the wreck for a moment
			lostYaw += dt * 0.12
			Camera.behind(lostPos, lostYaw, -0.32, 90, dt, {})
		else
			Showroom.render(dt)
		end
	end
	local fp = mode == "vehicle" and Pilot.hud.fp == true
	for v in View.list do
		ViewFx.update(v, dt, fp and v == Pilot.view)
	end
	local at = workspace.CurrentCamera.CFrame.Position
	Soldier.update(dt)
	Strikes.update()
	Builds.update(dt)
	Fx.update(dt)
	Finish.update(dt)
	Career.update(dt)
	Scenery.update(dt, at)
	Sky.update(dt)
	Audio.update(dt)
	Cockpit.update(dt)
	Fallen.update(live and mode == "limbo" and Menu.modal == nil)
	Hud.update(dt, if live and (mode == "vehicle" or mode == "foot") then mode else "none")
	Menu.update(dt, if inLobby then "lobby" else mode)
	-- the music follows the battle: calm in the menus, fast for the last ninety seconds
	local ends = (match:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()
	if inLobby or mode == "armory" or phase == "Vote" or (live and mode == "menu") then
		Music.play("menu")
	elseif phase == "End" then
		if not endTune then
			endTune = true
			Music.play(if match:GetAttribute("Winner") == me:GetAttribute("Side") then "victory" else "defeat")
		end
	elseif live and match:GetAttribute("Mode") ~= "FreeRoam" and ends < 90 then
		Music.play("final")
	elseif live then
		Music.play("battle")
	else
		Music.play(nil)
	end
	if phase ~= "End" then
		endTune = false
	end
	Music.update()
	if prefsAt and os.clock() > prefsAt then
		prefsAt = nil
		local all, flat = prefs()
		if flat ~= sentPrefs then
			sentPrefs = flat
			Net.Action:FireServer("Prefs", all)
		end
	end
	Touch.update(if mode == "vehicle" or mode == "foot" or mode == "lobby" then mode else "none")
	if os.clock() - slowAt > 1 then
		slowAt = os.clock()
		Sky.slow()
	end
end
RunService:BindToRenderStep("SteelHorizon", Enum.RenderPriority.Camera.Value + 1, frame)
