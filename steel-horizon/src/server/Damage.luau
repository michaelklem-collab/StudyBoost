--!nonstrict
-- What a hit breaks. Nothing here throws anyone out: a warhead tears off a wing, starts a
-- fire, knocks out a gunner or jams a turret, and the crew fights on in what is left.
--   rec.down  the machine is lost (kill credited) but still falling or rolling, crew aboard
--   rec.dead  it is a wreck
-- State the clients draw lives in attributes: module names 0..1, Fire, Doomed, PilotOut,
-- NoDriver, NoGunner, Crew, CrewMax, Ext, RepairAt, RepairFor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local D = {}
local S = Config.STUDS_PER_M
local clamp, abs, max, min, random = math.clamp, math.abs, math.max, math.min, math.random

D.MODULES = { "wingL", "wingR", "tail", "engine", "trackL", "trackR", "rotor", "fuel", "gun", "turret", "pilot" }
D.GONE = 0.02 -- at or below this a part is off or useless
D.WARHEAD = 0.2 -- share of the target's strength that separates a warhead from a shell
D.DOOMED = 28 -- seconds a lost aircraft may stay in the air before its fuel goes up
D.SWAP = 5 -- seconds for another man to climb into an empty seat
local AUTOLOADER = { ["T-72B3"] = true, ["T-80BVM"] = true, ["T-90M"] = true, ["T-14"] = true, ["ZTZ-99A"] = true }
local SPARE = { "loader", "hand", "engineer", "commander", "gunner", "driver" } -- who moves first

local function rnd(a, b)
	return a + (b - a) * random()
end

function D.crew(id: string, d): { string }
	if d.class == "tank" then
		return if AUTOLOADER[id] then { "driver", "gunner", "commander" } else { "driver", "gunner", "commander", "loader" }
	elseif d.class == "ifv" or d.class == "apc" then
		return { "driver", "gunner", "commander" }
	elseif d.boat then
		return { "driver", "gunner", "commander", "engineer", "hand" }
	elseif d.air then
		return {}
	end
	return if #d.weapons > 0 then { "driver", "gunner" } else { "driver" }
end

function D.arm(rec)
	local d = rec.d
	rec.mods = {}
	for _, m in D.MODULES do
		rec.mods[m] = 1
	end
	rec.men, rec.alive, rec.seatAt = {}, 0, {}
	for _, r in D.crew(rec.type, d) do
		rec.men[r] = true
		rec.alive += 1
	end
	rec.menMax = rec.alive
	rec.ext = if d.boat or d.class == "tank" then 2 elseif d.class == "car" then 1 else 1
	local m = rec.model
	m:SetAttribute("Crew", rec.alive)
	m:SetAttribute("CrewMax", rec.alive)
	m:SetAttribute("Ext", rec.ext)
end

local function flag(rec, name: string, on: boolean)
	rec.model:SetAttribute(name, if on then true else nil)
end

local function set(rec, name, v)
	v = clamp(v, 0, 1)
	if abs((rec.mods[name] or 1) - v) > 0.004 then
		rec.mods[name] = v
		rec.model:SetAttribute(name, math.floor(v * 100 + 0.5) / 100)
	end
end
D.set = set

-- lowers a module and reports the moment it gets worse in a way the crew would notice
local function hurt(rec, news, name: string, by: number)
	local old = rec.mods[name]
	if by <= 0 or old <= 0 then
		return
	end
	local v = old - by
	if v <= D.GONE then
		v = 0
	end
	set(rec, name, v)
	if v == 0 then
		table.insert(news, name .. "_off")
	elseif old > 0.55 and v <= 0.55 then
		table.insert(news, name)
	end
end

function D.ignite(rec, news)
	if not rec.fire and not rec.dead then
		rec.fire = os.clock()
		flag(rec, "Fire", true)
		if news then
			table.insert(news, "fire")
		end
	end
end
local function quench(rec)
	rec.fire, rec.putting = nil, nil
	flag(rec, "Fire", false)
end

-- crew ------------------------------------------------------------------------------------
local function seats(rec)
	rec.model:SetAttribute("Crew", rec.alive)
	flag(rec, "NoDriver", rec.men.driver == false)
	flag(rec, "NoGunner", rec.men.gunner == false)
end
local function casualty(rec, news, role: string)
	if rec.men[role] then
		rec.men[role] = false
		rec.alive -= 1
		rec.seatAt[role] = os.clock() + D.SWAP
		table.insert(news, role)
		seats(rec)
	end
end
local function manned(rec): boolean
	return rec.menMax == 0 or rec.alive >= (if rec.menMax >= 3 then 2 else 1)
end
local function anyone(rec): string?
	local list = {}
	for r, ok in rec.men do
		if ok then
			table.insert(list, r)
		end
	end
	return if #list > 0 then list[random(#list)] else nil
end

-- aircraft ----------------------------------------------------------------------------------
local function air(rec, amount: number, lp: Vector3, news)
	local d = rec.d
	local b = Rig.get(rec.type, d).model.bounds
	local jet = d.class == "jet"
	local part = amount / d.hp
	local zone
	if jet then
		zone = if abs(lp.X) > 2.3 * S then (if lp.X > 0 then "wingR" else "wingL") elseif lp.Z > (b.z1 - 5) * S then "tail" elseif lp.Z < (b.z0 + 6) * S then "nose" else "mid"
	else
		zone = if lp.Z > b.z1 * S * 0.45 then "tail" elseif lp.Y > 1.2 * S then "rotor" elseif lp.Z < (b.z0 + 3) * S then "nose" else "mid"
	end
	local dealt = amount
	if part >= D.WARHEAD then
		-- fragments go everywhere, most of them into what was nearest
		local near = if zone == "mid" or zone == "nose" then (if jet then ({ "wingL", "wingR", "tail", "engine" })[random(4)] else ({ "rotor", "tail", "engine" })[random(3)]) else zone
		hurt(rec, news, near, part * rnd(1, 1.9))
		local others = if jet then { "wingL", "wingR", "tail", "engine", "fuel" } else { "rotor", "tail", "engine", "fuel" }
		for _, m in others do
			if m ~= near and random() < 0.5 then
				hurt(rec, news, m, part * rnd(0.15, 0.6))
			end
		end
		if zone == "nose" or random() < 0.2 then
			hurt(rec, news, "pilot", part * rnd(0.2, 1))
		end
		if random() < 0.35 + (if rec.mods.fuel < 0.6 or near == "engine" then 0.25 else 0) then
			D.ignite(rec, news)
		end
		dealt *= 0.6
		if amount < 700 then -- one missile cripples; it does not make an aircraft vanish
			dealt = min(dealt, d.hp * 0.55)
		end
	else
		if zone == "nose" then
			hurt(rec, news, "pilot", part * 3)
			dealt *= 1.1
		elseif zone == "mid" then
			hurt(rec, news, "engine", part * (if jet then 0.9 else 1.1))
			hurt(rec, news, "fuel", part * 1.4)
		elseif zone == "tail" then
			hurt(rec, news, "tail", part * 1.8)
			hurt(rec, news, "engine", part * (if jet then 0.9 else 0))
			dealt *= 0.85
		elseif zone == "rotor" then
			hurt(rec, news, "rotor", part * 1.1)
			hurt(rec, news, "engine", part * 1.1)
		else
			hurt(rec, news, zone, part * 1.7)
			hurt(rec, news, "fuel", part * 0.6)
			dealt *= 0.75
		end
		if random() < part * (if rec.mods.fuel < 0.6 then 1.6 else 0.7) then
			D.ignite(rec, news)
		end
	end
	rec.zone = zone
	return dealt
end

-- losing any of these is losing the aircraft, however long it takes to reach the ground
local function flyable(rec, news): boolean
	local m = rec.mods
	if m.pilot <= 0 and not rec.out then
		if rec.d.seats >= 2 and not rec.second then
			rec.second = true
			set(rec, "pilot", 0.6)
			table.insert(news, "copilot")
		else
			rec.out = true
			flag(rec, "PilotOut", true)
		end
	end
	return not (rec.out or m.wingL <= 0 or m.wingR <= 0 or m.tail <= 0 or m.rotor <= 0)
end

-- armour and boats -----------------------------------------------------------------------------
-- share of the splinters that find each thing behind the plate: {front, side, rear}
local HULL = { driver = { 0.55, 0.3, 0.05 }, gunner = { 0.3, 0.3, 0.1 }, commander = { 0.25, 0.3, 0.1 }, loader = { 0.25, 0.3, 0.1 }, hand = { 0.3, 0.3, 0.3 }, engineer = { 0.1, 0.25, 0.5 }, engine = { 0.08, 0.4, 0.9 }, fuel = { 0.3, 0.4, 0.35 }, ammo = { 0.2, 0.34, 0.12 }, turret = { 0.12, 0.2, 0.08 } }
local TURRET = { gunner = { 0.55, 0.5, 0.25 }, commander = { 0.4, 0.5, 0.45 }, loader = { 0.4, 0.45, 0.4 }, hand = { 0.3, 0.3, 0.3 }, gun = { 0.6, 0.35, 0.2 }, turret = { 0.4, 0.35, 0.3 }, ammo = { 0.1, 0.24, 0.5 } }
local FACE = { front = 1, side = 2, rear = 3 }

local function innards(rec, news, dealt: number, face: string, turretHit: boolean)
	local d = rec.d
	local k = clamp(dealt / 340, 0, 1.25)
	local col = FACE[face]
	local inside: { [string]: { number } } = if turretHit and d.turret then TURRET else HULL
	for what, w in inside do
		if random() < w[col] * k then
			if what == "ammo" then
				if rec.ammo[1] and rec.ammo[1] > 0 and not (d.class == "car") then
					local full = rec.ammo[1] / d.weapons[1][2] -- an empty rack cannot explode
					if random() < 0.25 + 0.4 * full then
						table.insert(news, "ammo_off")
						return "Ammunition"
					end
					D.ignite(rec, news)
				end
			elseif what == "fuel" then
				hurt(rec, news, "fuel", rnd(0.3, 0.9))
				if random() < 0.45 then
					D.ignite(rec, news)
				end
			elseif rec.mods[what] then
				if what == "engine" or d.turret then
					hurt(rec, news, what, rnd(0.35, 1.1) * clamp(k, 0.3, 1))
					if what == "engine" and random() < 0.2 then
						D.ignite(rec, news)
					end
				end
			elseif rec.men[what] ~= nil then
				casualty(rec, news, what)
			end
		end
	end
	return nil
end

-- facing decides thickness, obliquity stretches it. Returns dealt, note, cause of death
local function armour(rec, amount: number, info, lp: Vector3, news)
	local d = rec.d
	local pen = info.pen or 0
	local ld = if info.dir then rec.root.CFrame:VectorToObjectSpace(info.dir) else Vector3.new(0, -1, 0)
	local a = d.armour
	local turretHit = d.turretY ~= nil and lp.Y + 0.85 * S > d.turretY * S
	if turretHit and d.class ~= "car" then
		ld = CFrame.Angles(0, -(rec.pose.yaw or 0), 0):VectorToObjectSpace(ld)
	end
	local ax, ay, az = abs(ld.X), abs(ld.Y), abs(ld.Z)
	local plate, cosv, face
	if ay > ax and ay > az then
		plate, cosv, face = a[4], ay, "side"
	elseif az > ax * 0.9 then
		face = if ld.Z > 0 then "front" else "rear"
		plate, cosv = if ld.Z > 0 then a[1] else a[3], az
	else
		plate, cosv, face = a[2], ax, "side"
	end
	local eff = plate / max(cosv, 0.35)
	local dealt = amount
	local inside = false
	if info.blast then
		dealt *= if info.crash then 1 else clamp(1.1 - plate / 420, 0.12, 1)
		inside = not info.crash and dealt > 160 and plate < 40 -- thin skins let the blast in
	elseif pen < eff then
		local r = pen / eff
		dealt *= if r < 0.6 then 0 else (r - 0.6) * 0.9
		if dealt < 1 then
			-- held by the plate, but a heavy shell still bends what sticks out of it
			if amount > 250 and random() < 0.3 then
				if turretHit then
					hurt(rec, news, if random() < 0.6 then "gun" else "turret", rnd(0.3, 0.8))
				elseif abs(lp.X) > 0.8 * S then
					hurt(rec, news, if lp.X > 0 then "trackR" else "trackL", rnd(0.4, 1.1))
				end
			end
			return 0, "ricochet"
		end
	else
		dealt *= clamp(0.75 + (pen / eff - 1) * 0.25, 0.75, 1.5)
		inside = true
	end
	-- low side hits and mines break running gear
	if not d.boat and lp.Y < -0.1 * S and abs(lp.X) > 0.9 * S and dealt > 12 and not info.crash then
		hurt(rec, news, if lp.X > 0 then "trackR" else "trackL", dealt / 220)
	end
	local cause
	if inside then
		cause = innards(rec, news, dealt, face, turretHit)
	end
	if d.class ~= "car" and not info.crash and amount < 800 then
		dealt = min(dealt * 0.7, d.hp * 0.5)
	end
	return dealt, nil, cause
end

-- entry point: applies one hit. Returns dealt, note, news, how it was lost (or nil)
function D.strike(rec, amount: number, info)
	local d = rec.d
	local lp = if info.pos then rec.root.CFrame:PointToObjectSpace(info.pos) else Vector3.zero
	local news = {}
	local dealt, note, cause
	if d.air then
		dealt = if info.crash then amount else air(rec, amount, lp, news)
	else
		dealt, note, cause = armour(rec, amount, info, lp, news)
		if note then
			return 0, note, news
		end
	end
	rec.hp -= dealt
	rec.model:SetAttribute("Health", max(0, math.floor(rec.hp)))
	if d.air then
		if info.crash then
			return dealt, nil, news, if rec.hp <= 0 or (rec.down and amount > 100) then "Impact" elseif not flyable(rec, news) then "down" else nil
		end
		if rec.hp <= 0 and not rec.down and flyable(rec, news) then
			-- the airframe itself gives way where it was weakest
			local weak = if d.class == "jet" then (if rec.zone == "wingL" or rec.zone == "wingR" or rec.zone == "tail" then rec.zone else ({ "wingL", "wingR", "tail" })[random(3)]) else (if rec.zone == "tail" then "tail" else "rotor")
			hurt(rec, news, weak, 1)
			D.ignite(rec, news)
		end
		if rec.hp < -0.5 * d.hp then
			return dealt, nil, news, "Breakup"
		elseif not flyable(rec, news) then
			return dealt, nil, news, "down"
		end
		return dealt, nil, news
	end
	if d.boat and dealt > d.hp * 0.08 then
		rec.leak = nil -- a new hole
	end
	if cause then
		return dealt, nil, news, cause
	elseif rec.hp <= 0 then
		return dealt, nil, news, if info.crash then "Impact" else "Hull"
	elseif not manned(rec) then
		return dealt, nil, news, "Crew"
	end
	return dealt, nil, news
end

-- what the crew can do about it ------------------------------------------------------------------
function D.extinguish(rec): boolean
	if rec.fire and rec.ext > 0 and not rec.putting and not rec.dead then
		rec.putting = os.clock() + 1.4
		return true
	end
	return false
end

local FIX = { "engine", "trackL", "trackR", "gun", "turret", "fuel" }
function D.broken(rec): number
	local n = 0
	for _, m in FIX do
		n += max(0, 0.98 - rec.mods[m])
	end
	return n
end
-- starts or stops field repairs; the vehicle must stand still. Aircraft need a base for that.
function D.repair(rec): string?
	if rec.repair then
		rec.repair = nil
		rec.model:SetAttribute("RepairAt", nil)
		return nil
	elseif rec.d.air or rec.dead then
		return nil
	elseif rec.fire then
		return "Put the fire out first."
	elseif rec.root.AssemblyLinearVelocity.Magnitude > 8 then
		return "Stop the vehicle to repair."
	end
	local need = D.broken(rec) + (if rec.leak then 1 else 0)
	if need < 0.05 then
		return "Nothing to repair."
	end
	local time = clamp(5 + need * 7, 6, 24)
	rec.repair = os.clock() + time
	rec.model:SetAttribute("RepairFor", time)
	rec.model:SetAttribute("RepairAt", workspace:GetServerTimeNow() + time)
	return nil
end
local function mend(rec)
	rec.repair = nil
	rec.model:SetAttribute("RepairAt", nil)
	for _, m in FIX do
		set(rec, m, max(rec.mods[m], 0.85))
	end
	D.tell(rec, { "repaired" })
end

function D.heal(rec, busy: boolean): boolean -- one second at a base, dock or supply truck
	if rec.fire then
		quench(rec)
	end
	for name, v in rec.mods do
		if v < 1 then
			set(rec, name, v + 0.1)
			busy = true
		end
	end
	if rec.alive < rec.menMax then
		for r, ok in rec.men do
			if not ok then
				rec.men[r] = true
				rec.alive += 1
				break
			end
		end
		seats(rec)
		busy = true
	end
	local full = if rec.d.boat or rec.d.class == "tank" then 2 else 1
	if rec.ext < full then
		rec.ext = full
		rec.model:SetAttribute("Ext", full)
	end
	return busy
end

-- messages: the crew hears what broke, the shooter sees what he broke
function D.tell(rec, news, killer)
	if #news == 0 then
		return
	end
	for _, p in rec.crew do
		if p then
			Net.Event:FireClient(p, "Broken", news)
		end
	end
	if killer and killer.player and killer.id ~= rec.id then
		Net.Event:FireClient(killer.player, "Crit", news)
	end
end

local function drain(rec, amount: number)
	rec.hp -= amount
	rec.model:SetAttribute("Health", max(0, math.floor(rec.hp)))
end

-- fires, repairs, empty seats, flooding. 10 Hz. Returns how the vehicle was lost, or nil
function D.tick(rec, dt: number, speed: number): string?
	local d, now = rec.d, os.clock()
	local news = {}
	local lost
	if rec.hp < d.hp * 0.16 and not rec.fire and not rec.lit then
		rec.lit = true -- wrecked machines catch fire on their own, once
		D.ignite(rec, news)
	end
	if rec.fire then
		if rec.putting and now >= rec.putting then
			quench(rec)
			rec.ext -= 1
			rec.model:SetAttribute("Ext", rec.ext)
			table.insert(news, "fire_out")
		elseif d.air then
			drain(rec, d.hp * 0.018 * dt * (if rec.down then 2 else 1))
			hurt(rec, news, "engine", 0.03 * dt)
			hurt(rec, news, "fuel", 0.02 * dt)
			if not rec.down and random() < dt * (if speed > d.vmax * 0.85 then 0.14 else 0.03) then -- the slipstream blows it out
				quench(rec)
				table.insert(news, "fire_out")
			end
			if rec.hp <= 0 then
				lost = if not rec.down then "down" elseif rec.hp < -0.4 * d.hp then "Fire" else nil
				if lost == "down" and flyable(rec, news) then
					hurt(rec, news, if d.class == "jet" then (if random() < 0.5 then "wingL" else "wingR") else "tail", 1)
				end
			end
		else
			drain(rec, d.hp * 0.014 * dt)
			hurt(rec, news, "engine", 0.012 * dt)
			if random() < dt * 0.05 then
				local who = anyone(rec)
				if who then
					casualty(rec, news, who)
				end
			end
			local rack = rec.ammo[1] and rec.ammo[1] / d.weapons[1][2] or 0
			if d.class ~= "car" and random() < dt * 0.02 * rack then
				lost = "Ammunition"
			elseif rec.hp <= 0 then
				lost = "Fire"
			elseif not manned(rec) then
				lost = "Crew"
			elseif random() < dt * 0.035 then
				quench(rec)
				table.insert(news, "fire_out")
			end
		end
	end
	if not lost and not d.air then
		for role in rec.seatAt do -- someone takes over an empty seat
			if now >= rec.seatAt[role] then
				rec.seatAt[role] = nil
				if (role == "driver" or role == "gunner") and rec.men[role] == false then
					for _, from in SPARE do
						if from ~= role and rec.men[from] and not (from == "driver" and role == "gunner") then
							rec.men[from], rec.men[role] = false, true
							table.insert(news, role .. "_new")
							if from == "gunner" then
								rec.seatAt.gunner = nil
							end
							break
						end
					end
					seats(rec)
				end
			end
		end
		if d.boat then -- a holed hull takes water until the pumps and patches win
			if rec.hp < d.hp * 0.45 and rec.leak ~= false then
				rec.leak = true
				drain(rec, d.hp * 0.006 * dt)
				if rec.hp <= 0 then
					lost = "Sunk"
				end
			end
			if (rec.leak == true) ~= (rec.model:GetAttribute("Flooding") == true) then
				flag(rec, "Flooding", rec.leak == true)
				if rec.leak then
					table.insert(news, "flooding")
				end
			end
		end
	end
	if rec.repair then
		if speed > 11 then
			rec.repair = nil
			rec.model:SetAttribute("RepairAt", nil)
		elseif now >= rec.repair then
			if d.boat then
				rec.leak = false
			end
			mend(rec)
		end
	end
	D.tell(rec, news, if rec.lastHurt and now - rec.lastHurt < 30 then rec.lastKiller else nil)
	return lost
end

-- can the crew still work the turret and the trigger?
function D.canFire(rec, w): boolean
	if rec.out then
		return false
	end
	if rec.d.air then
		return true
	end
	return rec.men.gunner ~= false and not (w.mount == "turret" and rec.mods.gun <= D.GONE)
end

return D
