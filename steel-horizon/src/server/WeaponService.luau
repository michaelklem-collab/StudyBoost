--!nonstrict
--!native
-- Authoritative ballistics. Clients ask to fire; the server checks ammo, rate of fire,
-- muzzle position and arc, then flies every round, rocket, bomb and missile itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Weapons = require(Shared.Defs.Weapons) :: any
local Kits = require(Shared.Defs.Kits)
local Gear = require(Shared.Defs.Gear)
local Net = require(Shared.Net)
local Vehicles = require(script.Parent.VehicleService)
local Destruction = require(script.Parent.Destruction)
local Damage = require(script.Parent.Damage)
local Builder = require(script.Parent.MapBuilder)
local Profile = require(script.Parent.Profile)
local W = {}

local bullets, missiles, decoys = {}, {}, {}
local missileId = 0
local shots, impacts = {}, {}
local infantry = {} -- [player] = {slot cooldowns, mags}
-- soldiers without a player behind them (Squad): [character] = {Name, team, Character, UserId = 0, ...}.
-- They can stand wherever a player is expected as the one who fires.
W.soldiers = {}

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = false
rp.CollisionGroup = "Projectile"

local function killerOf(rec, player)
	if (player ~= nil and typeof(player) ~= "Instance") then
		return { team = player.team, bot = player.Name }
	end
	return { id = rec and rec.id, player = player, team = if rec then rec.team else player and player:GetAttribute("Side"), bot = rec and rec.bot }
end

W.hurt = setmetatable({}, { __mode = "k" }) :: any -- [humanoid] = {[player] = when}

-- Things that belong to a side and can be shot at but are neither people, vehicles nor
-- buildings: generators, a gunship. {team, part, reach, hit(self, damage, killer, pos, weapon)}
W.things = {}
W.byPart = {}
function W.thing(t, parts)
	W.things[t] = true
	for _, p in parts do
		W.byPart[p] = t
	end
	t.parts = parts
	return t
end
function W.forget(t)
	W.things[t] = nil
	for _, p in t.parts do
		W.byPart[p] = nil
	end
end
-- returns true if the part belonged to such a thing, whoever owns it
function W.strike(part, damage: number, killer, pos: Vector3, w): boolean
	local t = W.byPart[part]
	if not t then
		return false
	end
	if killer and killer.team ~= t.team then
		local dealt = t:hit(damage, killer, pos, w)
		if killer.player and dealt and dealt > 0 then
			Net.Event:FireClient(killer.player, "Hit", dealt, nil, t.dead)
		end
	end
	return true
end

-- whatever breaks in here is this player's work (missions, achievements)
local function wreck(killer, f, ...)
	local was = Destruction.broke
	f(...)
	local n = Destruction.broke - was
	if n > 0 and killer and typeof(killer.player) == "Instance" then
		Profile.stat(killer.player, "blocks", n)
	end
end

-- writes down who is hurting this man, for the kill feed
local function blame(hum, weapon: string, killer, head: boolean?, from: Vector3?)
	hum:SetAttribute("From", from)
	hum:SetAttribute("Head", head or nil)
	hum:SetAttribute("Support", killer and killer.support or nil)
	if killer and killer.player then -- for the assist
		W.hurt[hum] = W.hurt[hum] or {}
		W.hurt[hum][killer.player] = os.clock()
	end
	hum:SetAttribute("Weapon", weapon)
	hum:SetAttribute("Killer", killer and killer.player and killer.player.Name or nil)
	hum:SetAttribute("KillerBot", killer and killer.bot or nil)
	hum:SetAttribute("KillerSide", killer and killer.team or nil)
end
W.blame = blame

-- radial damage to vehicles and people, then the environment
function W.blast(pos: Vector3, radius: number, power: number, killer, weapon: string, ignore)
	for _, rec in Vehicles.list do
		if rec ~= ignore and not rec.dead then
			local h = rec.root.Position
			local dist = (h - pos).Magnitude - (if rec.d.air then 8 else 5)
			if rec.d.boat and dist > 0 then -- long hulls: measure to the nearest plank, not the middle
				local l = rec.root.CFrame:PointToObjectSpace(pos)
				local s = rec.root.Size / 2
				dist = math.max(0, (l - Vector3.new(math.clamp(l.X, -s.X, s.X), math.clamp(l.Y, -s.Y, s.Y), math.clamp(l.Z, -s.Z, s.Z))).Magnitude - 2)
			end
			if dist < radius then
				local f = 1 - math.clamp(dist / radius, 0, 1)
				Vehicles.shove(rec, pos, power * f)
				Vehicles.damage(rec, power * f, { pos = pos, dir = (h - pos).Unit, blast = true, killer = killer, weapon = weapon })
			end
		end
	end
	local function person(char, side, player)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char.PrimaryPart
		if hum and root and hum.Health > 0 then
			local dist = (root.Position - pos).Magnitude
			if player and W.shielded(player) then
				return
			end
			if dist < radius * 1.25 and not (killer and killer.team == side and (player == nil or killer.player ~= player)) then
				local cover = 1
				if Builder.world.voxel and not Builder.world.grid:clear(pos + Vector3.new(0, 0.6, 0), root.Position) then
					cover = 0.35 -- behind blocks
				end
				blame(hum, weapon, killer, nil, pos)
				hum:TakeDamage(power * (1 - dist / (radius * 1.25)) * 1.1 * cover)
			end
		end
	end
	for _, pl in Players:GetPlayers() do
		person(pl.Character, pl:GetAttribute("Side"), pl)
	end
	for char, bot in table.clone(W.soldiers) do
		person(char, bot.team, nil)
	end
	for t in table.clone(W.things) do
		local dist = (t.part.Position - pos).Magnitude - t.reach
		if dist < radius and killer and killer.team ~= t.team then
			W.strike(t.part, power * (1 - math.clamp(dist / radius, 0, 1)) * (if weapon == "Satchel charge" then 2.4 else 1), killer, pos, nil)
		end
	end
	wreck(killer, Destruction.blast, pos, radius, power)
end
Vehicles.blast = W.blast

local function explode(pos, w, killer, normal, direct)
	Net.Event:FireAllClients("Explosion", pos, w.blast, if normal and normal.Y > 0.5 then "ground" else "air", w.id)
	W.blast(pos, w.blast, w.blastDmg or w.dmg * 0.4, killer, w.name, direct)
end
W.explode = explode

local function filterFor(rec, player)
	local list = {}
	if rec then
		table.insert(list, rec.model)
	end
	if player and player.Character then
		table.insert(list, player.Character)
	end
	return list
end

local function resolve(p, hit, vel)
	local w = p.w
	local part = hit.Instance
	local rec = Vehicles.fromPart(part)
	local dir = vel.Unit
	if rec then
		local range = (hit.Position - p.from).Magnitude
		local fall = if w.kind == "gun" and w.pen < 200 then math.clamp(1.15 - range / (w.range * 1.6), 0.55, 1) else 1
		local dealt, note = Vehicles.damage(rec, w.dmg * fall, { pos = hit.Position, dir = dir, pen = w.pen * fall, killer = p.killer, weapon = w.name })
		if p.killer.player then
			Net.Event:FireClient(p.killer.player, "Hit", dealt or 0, note, rec.dead or rec.down)
		end
		table.insert(impacts, { hit.Position, hit.Normal, if note then "ricochet" else "metal", w.size or 0.3 })
	else
		local char = part:FindFirstAncestorOfClass("Model")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			local victim = W.soldiers[char] or Players:GetPlayerFromCharacter(char)
			local side = if (victim ~= nil and typeof(victim) ~= "Instance") then victim.team else victim and victim:GetAttribute("Side")
			if typeof(victim) == "Instance" and W.shielded(victim) then
				if p.killer.player then
					Net.Event:FireClient(p.killer.player, "Hit", 0, "shield", false)
				end
			elseif not victim or side ~= p.killer.team then
				local head = part.Name == "Head"
				blame(hum, w.name, p.killer, head and not w.blast, p.from)
				hum:TakeDamage(w.dmg * (if head then 3 else 1.2))
				if p.killer.player then
					Net.Event:FireClient(p.killer.player, "Hit", w.dmg, if head then "head" else "flesh", hum.Health <= 0)
				end
			end
			table.insert(impacts, { hit.Position, hit.Normal, "flesh", 0.2 })
		else
			local mat = hit.Material.Name
			table.insert(impacts, { hit.Position, hit.Normal, if mat == "Water" then "water" elseif part:IsA("Terrain") then "dirt" else (if part.Material == Enum.Material.Glass then "glass" else "concrete"), w.size or 0.3 })
			if not part:IsA("Terrain") and not W.strike(part, w.dmg, p.killer, hit.Position, w) then
				wreck(p.killer, Destruction.hit, part, w.dmg * (if w.pen > 200 then 2.2 else 1), dir * 14, hit.Position)
			end
		end
	end
	if (w.blast or 0) >= 5 then
		explode(hit.Position, w, p.killer, hit.Normal, rec)
	elseif (w.blast or 0) > 0 then
		W.blast(hit.Position, w.blast, w.blastDmg or 4, p.killer, w.name, rec)
	end
end

-- killer: who gets the credit, if that is not the one who fires (sentry guns, air support)
-- shown: the client of the one who fires does not draw this round by itself
-- how steady somebody on foot holds his weapon: crouched it is best, in a jump worst
function W.steady(player): number
	local char = typeof(player) == "Instance" and (player :: any).Character
	local root = char and char.PrimaryPart
	local hum = root and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return 1
	end
	local v = root.AssemblyLinearVelocity
	local fast = Vector3.new(v.X, 0, v.Z).Magnitude
	if hum.FloorMaterial == Enum.Material.Air then
		return 1.9
	end
	return (if fast > 24 then 1.6 elseif fast > 5 then 1.15 else 1) * (if char:GetAttribute("Low") == 1 then 0.7 else 1)
end

function W.shoot(rec, player, w, origin, dir, inherit, killer, shown)
	if rec then
		rec.fired = true -- ends spawn protection
	end
	local spread = (w.spread or 0) * (if rec then 1 else W.steady(player))
	local d = (dir + Vector3.new((math.random() - 0.5), (math.random() - 0.5), (math.random() - 0.5)) * spread * 2).Unit
	local vel = d * w.speed + (inherit or Vector3.zero)
	table.insert(bullets, { pos = origin, from = origin, vel = vel, w = w, t = 0, life = w.range / math.max(w.speed, 200) * 1.2 + (if w.accel then 1 else 0), killer = killer or killerOf(rec, player), filter = filterFor(rec, player), g = (w.gravity or 0.55) * 32 })
	-- a suppressed weapon is announced by a negative number
	table.insert(shots, { Weapons.INDEX[w.id] * (if w.quiet then -1 else 1), if rec then rec.id else 0, origin, vel, if shown or not player then 0 else player.UserId or 0, if rec then rec.team elseif typeof(player) == "Instance" then player:GetAttribute("Side") elseif player then player.team else nil })
end

function W.launch(rec, player, w, origin, dir, inherit, target, point, killer)
	if rec then
		rec.fired = true
	end
	missileId = missileId % 65000 + 1
	local m = {
		id = missileId, pos = origin, dir = dir, vel = inherit + (if w.mount == "drop" then Vector3.new(0, -8, 0) else dir * w.speed), w = w, t = 0, target = target, point = point,
		killer = killer or killerOf(rec, player), filter = filterFor(rec, player), rec = rec, player = if (player ~= nil and typeof(player) ~= "Instance") then nil else player, from = origin,
	}
	if w.torpedo then -- leaves along the tube, then turns on to the ordered course
		m.course = Vector3.new(dir.X, 0, dir.Z).Unit
		local bow = rec.root.CFrame.LookVector
		m.dir = Vector3.new(bow.X, 0, bow.Z).Unit
		m.vel = m.dir * w.speed
	end
	missiles[missileId] = m
	Net.Event:FireAllClients("Missile", missileId, Weapons.INDEX[w.id], origin, m.vel, if rec then rec.id else 0, if target then target.id else 0)
	return m
end

function W.drop(rec, player, w, origin, inherit)
	W.launch(rec, player, w, origin, rec.root.CFrame.LookVector, inherit, nil, nil)
end

-- can this seeker see the target? shared by lock validation and terminal guidance
function W.sees(rec, w, target): boolean
	return W.seesFrom(rec.root.CFrame, w, target)
end
function W.seesFrom(cf: CFrame, w, target): boolean
	if not target or target.dead or target.down or not target.root.Parent then
		return false
	end
	local to = target.root.Position - cf.Position
	local dist = to.Magnitude
	local range = w.range or 3000
	if w.seeker == "radar" then
		range *= 1 - (target.d.stealth or 0)
		if not target.d.air then
			return false
		end
	elseif w.seeker == "ir" then
		if not target.d.air then
			return false
		end
		local tail = target.root.CFrame.LookVector:Dot(to.Unit) -- hotter from behind
		range *= 0.72 + 0.28 * math.max(tail, 0) + 0.35 * math.clamp((target.pose.throttle or 0) - 1, 0, 0.1) * 10
	end
	if w.seeker == "top" and target.d.air then
		return false
	end
	if dist > range then
		return false
	end
	return math.deg(math.acos(math.clamp(cf.LookVector:Dot(to.Unit), -1, 1))) < (w.cone or 25) + 8
end

function W.flares(rec)
	local now = os.clock()
	if rec.flares <= 0 or now - rec.flareAt < 0.9 or not rec.d.air then
		return
	end
	rec.flareAt = now
	rec.flares -= 4
	rec.model:SetAttribute("Flares", rec.flares)
	table.insert(decoys, { pos = rec.root.Position, vel = rec.root.AssemblyLinearVelocity * 0.75 + Vector3.new(0, -20, 0), t = 0, owner = rec.id })
	Net.Event:FireAllClients("Flares", rec.id)
	for _, m in missiles do -- each salvo gives a chance to break lock
		if m.target == rec and m.w.flare and not m.spoofed then
			local close = (m.pos - rec.root.Position).Magnitude
			local aspect = 1 + 0.4 * math.abs(m.dir:Dot(rec.root.CFrame.RightVector)) -- beaming helps
			if close < 1700 and math.random() < m.w.flare * aspect then
				m.spoofed = true
				m.decoy = decoys[#decoys]
				m.target = nil
			end
		end
	end
end

function W.smokeScreen(rec)
	local now = os.clock()
	if rec.d.air or now - rec.flareAt < 18 then
		return
	end
	rec.flareAt = now
	rec.smokeUntil = now + 12
	Net.Event:FireAllClients("SmokeScreen", rec.id)
end

-- validated fire request for a vehicle weapon slot
function W.request(rec, player, slot, origin, dir, targetId, point)
	local entry = rec.d.weapons[slot]
	if not entry or rec.dead or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then
		return
	end
	local w = Weapons[entry[1]]
	if not (dir.Magnitude > 0.5 and dir.Magnitude < 1.5) then -- written so that NaN fails too
		return
	end
	dir = dir.Unit
	local now = os.clock()
	local gap = 60 / w.rpm * (rec.d.haste or 1)
	if rec.ammo[slot] <= 0 or now < rec.cool[slot] - gap * 0.4 or not Damage.canFire(rec, w) then
		return
	end
	rec.cool[slot] = math.max(now, rec.cool[slot]) + gap -- token style: tolerates jitter, not speed-up
	if rec.cool[slot] > now + gap * 3 then
		return
	end
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	if not ((origin - cf.Position).Magnitude <= 34 + (if rec.d.boat then rec.root.Size.Z * 0.5 else 0) + vel.Magnitude * 0.4) then
		return
	end
	if w.mount ~= "turret" and w.kind ~= "missile" and w.mount ~= "drop" and cf.LookVector:Dot(dir) < 0.94 then
		return
	end
	rec.ammo[slot] -= 1
	rec.model:SetAttribute("Ammo" .. slot, rec.ammo[slot])
	rec.lastFired = now
	if w.kind == "gun" or w.kind == "rocket" then
		W.shoot(rec, player, w, origin, dir, if rec.d.air then vel else vel * 0.5)
		if w.recoil and not rec.d.air then
			Net.Event:FireAllClients("Recoil", rec.id, w.recoil)
		end
	elseif w.kind == "bomb" then
		W.drop(rec, player, w, origin, vel)
	else
		local target = targetId and Vehicles.list[targetId]
		if w.seeker == "ir" or w.seeker == "radar" then
			if target and (target.team == rec.team or not W.sees(rec, w, target)) then
				target = nil
			end
			if target then
				local p = target.crew[1]
				if p then
					Net.Event:FireClient(p, "Launch", rec.id, w.seeker)
				end
				target.threat = now
			end
		end
		if typeof(point) ~= "Vector3" or not ((point - cf.Position).Magnitude <= 9000) then
			point = nil
		end
		W.launch(rec, player, w, origin, dir, vel, target, point)
	end
end

local function stepBullets(dt)
	local i = 1
	while i <= #bullets do
		local b = bullets[i]
		local w = b.w
		b.t += dt
		if w.accel and b.t < 1 then
			b.vel += b.vel.Unit * w.accel * dt
		end
		b.vel += Vector3.new(0, -b.g * dt, 0)
		local step = b.vel * dt
		rp.FilterDescendantsInstances = b.filter
		local hit = workspace:Raycast(b.pos, step, rp)
		if hit then
			resolve(b, hit, b.vel)
		end
		if hit or b.t > b.life then
			bullets[i] = bullets[#bullets]
			bullets[#bullets] = nil
		else
			b.pos += step
			i += 1
		end
	end
end

local function guide(m, dt)
	local w = m.w
	local goal, gvel
	if m.decoy then
		goal, gvel = m.decoy.pos, m.decoy.vel
	elseif w.seeker == "ir" or w.seeker == "radar" or w.seeker == "top" then
		local t = m.target
		if t and not t.dead and t.root.Parent then
			-- semi-active missiles need the launcher to keep the target illuminated
			if w.semi and m.rec and (m.rec.dead or m.rec.gone or m.rec.root.CFrame.LookVector:Dot((t.root.Position - m.rec.root.Position).Unit) < 0.45) then
				m.target = nil
				return
			end
			goal, gvel = t.root.Position, t.root.AssemblyLinearVelocity
			if w.seeker == "top" then -- fly over it, then straight down
				local flat = Vector3.new(goal.X - m.pos.X, 0, goal.Z - m.pos.Z).Magnitude
				goal += Vector3.new(0, math.clamp((flat - 45) * 0.42, 0, 170), 0)
			end
		end
	elseif w.seeker == "laser" then
		goal, gvel = m.point, Vector3.zero
	elseif w.seeker == "wire" and m.aim and m.rec and not m.rec.dead then
		-- beam rider: stay on the gunner's line of sight
		local o, d = m.aim[1], m.aim[2]
		local along = (m.pos - o):Dot(d)
		goal, gvel = o + d * (along + m.vel.Magnitude * 0.45 + 20), Vector3.zero
	end
	if not goal then
		return
	end
	local to = goal - m.pos
	local dist = to.Magnitude
	local speed = math.max(m.vel.Magnitude, 60)
	local tgo = math.min(dist / speed, 4)
	local lead = (goal + (gvel :: Vector3) * tgo * 0.9 - m.pos).Unit
	if lead:Dot(m.dir) < (if w.seeker == "top" then -0.6 else 0.1) and w.seeker ~= "laser" then -- outside the gimbal
		m.target = nil
		return
	end
	local ang = math.acos(math.clamp(m.dir:Dot(lead), -1, 1))
	local maxTurn = w.turn * dt * math.clamp(speed / 300, 0.25, 1)
	if ang > 1e-4 then
		m.dir = m.dir:Lerp(lead, math.min(1, maxTurn / ang)).Unit
	end
	return dist, goal
end

local function endMissile(m, pos, normal, direct)
	missiles[m.id] = nil
	Net.Event:FireAllClients("MissileEnd", m.id, pos)
	explode(pos, m.w, m.killer, normal, direct)
end

local function stepMissiles(dt)
	for id, m in missiles do
		local w = m.w
		m.t += dt
		local dist, goal
		if m.t > 0.25 and w.kind == "missile" and not w.torpedo then
			dist, goal = guide(m, dt)
		end
		if w.torpedo then
			local depth = Builder.world.sea - 0.8
			if m.pos.Y > depth + 0.5 then -- still dropping into the water
				m.vel = Vector3.new(m.vel.X, m.vel.Y - 60 * dt, m.vel.Z)
			else
				local ang = math.acos(math.clamp(m.dir:Dot(m.course), -1, 1))
				if ang > 1e-3 then
					m.dir = m.dir:Lerp(m.course, math.min(1, w.turn * dt / ang)).Unit
				end
				local speed = math.min(w.vmax, Vector3.new(m.vel.X, 0, m.vel.Z).Magnitude + w.accel * dt)
				m.vel = m.dir * speed + Vector3.new(0, math.clamp((depth - m.pos.Y) * 4, -6, 6), 0)
			end
		elseif w.kind == "bomb" or (w.bomb and w.accel == 0) then
			m.vel += Vector3.new(0, -42 * dt, 0)
			if w.bomb and m.point and m.t > 0.4 then -- glide kit steers the fall
				local tgo = math.max((m.pos - m.point).Magnitude / math.max(m.vel.Magnitude, 80), 0.2)
				local want = (m.point - m.pos) / tgo
				local dv = want - m.vel
				local lim = 150 * dt
				m.vel += if dv.Magnitude > lim then dv.Unit * lim else dv
			end
			m.dir = m.vel.Unit
		else
			local speed = m.vel.Magnitude
			if m.t > 0.2 then
				if m.t < w.burn + 0.2 then
					speed = math.min(w.vmax, speed + w.accel * dt)
				else
					speed = math.max(60, speed - speed * 0.16 * dt)
				end
				m.vel = m.vel:Lerp(m.dir * speed, math.min(1, dt * 9))
				if m.vel.Magnitude < speed * 0.98 then
					m.vel = m.vel.Unit * speed
				end
			end
			if not goal then
				m.vel += Vector3.new(0, -14 * dt, 0)
				m.dir = m.vel.Unit
			end
		end
		local step = m.vel * dt
		rp.FilterDescendantsInstances = m.filter
		rp.IgnoreWater = w.torpedo == true
		local hit = workspace:Raycast(m.pos, step, rp)
		rp.IgnoreWater = false
		if hit then
			local rec = Vehicles.fromPart(hit.Instance)
			if rec and rec.aps > 0 and rec.team ~= m.killer.team and w.kind == "missile" and not w.bomb then
				rec.aps -= 1 -- hard-kill system intercepts
				missiles[id] = nil
				Net.Event:FireAllClients("MissileEnd", id, hit.Position)
				Net.Event:FireAllClients("Explosion", hit.Position, 7, "air")
				continue
			end
			if rec then
				local dealt = Vehicles.damage(rec, w.dmg, { pos = hit.Position, dir = m.dir, pen = w.pen, killer = m.killer, weapon = w.name })
				if m.player then
					Net.Event:FireClient(m.player, "Hit", dealt, nil, rec.dead or rec.down)
				end
			elseif not W.strike(hit.Instance, w.dmg, m.killer, hit.Position, w) then
				wreck(m.killer, Destruction.hit, hit.Instance, w.dmg, m.dir * 20, hit.Position)
			end
			endMissile(m, hit.Position, hit.Normal, rec)
			continue
		end
		-- proximity fuse, evaluated along the segment so fast passes still trigger
		if (w.fuse or 0) > 0 and m.target and dist and dist < w.fuse + step.Magnitude then
			local rel = (goal - m.pos)
			local t = math.clamp(rel:Dot(step) / math.max(step:Dot(step), 1e-3), 0, 1)
			if (goal - (m.pos + step * t)).Magnitude < w.fuse then
				local rec = m.target
				local p = m.pos + step * t
				local dealt = Vehicles.damage(rec, w.dmg, { pos = p, dir = m.dir, pen = w.pen, killer = m.killer, weapon = w.name })
				if m.player then
					Net.Event:FireClient(m.player, "Hit", dealt, nil, rec.dead or rec.down)
				end
				endMissile(m, p, nil, rec)
				continue
			end
		end
		m.pos += step
		if m.t > (w.life or 30) then
			endMissile(m, m.pos)
		end
	end
	for i = #decoys, 1, -1 do
		local d = decoys[i]
		d.t += dt
		d.vel += Vector3.new(-d.vel.X * dt, -30 * dt, -d.vel.Z * dt)
		d.pos += d.vel * dt
		if d.t > 3.5 then
			table.remove(decoys, i)
		end
	end
end

function W.step(dt: number)
	local sub = math.max(1, math.ceil(dt / (1 / 45)))
	for _ = 1, sub do
		stepBullets(dt / sub)
		stepMissiles(dt / sub)
	end
	if #shots > 0 then
		for i = 1, #shots, 11 do
			Net.Shots:FireAllClients("Shots", table.move(shots, i, math.min(i + 10, #shots), 1, {}))
		end
		shots = {}
	end
	if #impacts > 0 then
		for i = 1, math.min(#impacts, 48), 12 do
			Net.Shots:FireAllClients("Impacts", table.move(impacts, i, math.min(i + 11, #impacts), 1, {}))
		end
		impacts = {}
	end
end

function W.broadcast()
	local out = {}
	for id, m in missiles do
		table.insert(out, { id, m.pos, m.vel })
		if #out == 20 then
			Net.Missiles:FireAllClients(out)
			out = {}
		end
	end
	if #out > 0 then
		Net.Missiles:FireAllClients(out)
	end
end

function W.clear()
	table.clear(W.soldiers)
	table.clear(W.things)
	table.clear(W.byPart)
	table.clear(bullets)
	table.clear(missiles)
	table.clear(decoys)
end

function W.threatsTo(rec)
	local best
	for _, m in missiles do
		if m.target == rec then
			local d = (m.pos - rec.root.Position).Magnitude
			best = math.min(best or 1e9, d)
		end
	end
	return best
end

-- soldiers ------------------------------------------------------------------------------------
-- What this player carries: a kit (Defs/Kits), or the loadout from the armoury. Every count lives
-- here and is only shown to the client; so are the attachments, which change the numbers.
function W.arm(player, kitId: string?)
	local kit = Kits[kitId or player:GetAttribute("Kit") or Kits.DEFAULT]
	if type(kit) ~= "table" or not kit.arms then
		kit = Kits[Kits.DEFAULT]
	end
	W.disarm(player)
	local own = Profile.loadoutOf(player)
	local arms, packed = {}, {}
	local s = { kit = kit, w = {}, held = {}, mag = {}, reserve = {}, cool = {}, ready = {}, frags = kit.frags, smokes = kit.smokes, threw = 0, boom = "Frag", melee = own.melee, charges = {}, struck = 0, turn = { 0, 0, 0 }, run = { 0, 0, 0 }, slot = 1 }
	if kit.custom then
		arms = { own.primary, own.launcher, own.sidearm }
		s.boom = own.explosive
		s.frags = Gear.COUNT[s.boom]
	else
		arms = kit.arms
	end
	s.most = s.frags
	for i = 1, 3 do
		local id = arms[i]
		local mods = if kit.custom and id then own.mods[id] else nil
		local w = if id then Gear.tune(id, mods) else nil
		s.w[i] = w
		s.mag[i], s.reserve[i], s.cool[i], s.ready[i] = if w then w.mag else 0, if w then w.reserve else 0, 0, 0
		if w then
			s.held[i] = Gear.pack(id, mods, own.skins[id], own.charm)
			table.insert(packed, s.held[i])
		end
		player:SetAttribute("Mag" .. i, s.mag[i])
		player:SetAttribute("Reserve" .. i, s.reserve[i])
	end
	s.held[5] = Gear.pack(s.melee, nil, own.skins[s.melee])
	player:SetAttribute("Arms", table.concat(packed, ";"))
	player:SetAttribute("Boom", s.boom)
	player:SetAttribute("Melee", s.held[5])
	player:SetAttribute("Charges", 0)
	player:SetAttribute("Frags", s.frags)
	player:SetAttribute("Smokes", s.smokes)
	player:SetAttribute("Kit", kit.id)
	player:SetAttribute("Supplies", kit.supplies) -- for the hammer (Works)
	infantry[player] = s
end
-- charges that were never set off go with their owner
function W.disarm(player)
	local s = infantry[player]
	for _, c in if s then s.charges else {} do
		c:Destroy()
	end
	infantry[player] = nil
end

-- a hand of ammunition from a supply crate
function W.resupply(player)
	local s = infantry[player]
	if not s then
		return
	end
	for i, w in s.w do
		local n = math.min(w.reserve, s.reserve[i] + math.max(1, math.floor(w.reserve / 5)))
		if n ~= s.reserve[i] then
			s.reserve[i] = n
			player:SetAttribute("Reserve" .. i, n)
			if s.mag[i] == 0 and s.slot == i then
				W.reload(player, i)
			end
		end
	end
	s.frags, s.smokes = math.min(s.most, s.frags + 1), math.min(s.kit.smokes, s.smokes + 1)
	player:SetAttribute("Frags", s.frags)
	player:SetAttribute("Smokes", s.smokes)
end

-- Reloading. A magazine counts when it is in; shotguns and grenade launchers take one round after
-- the other. Whoever changes his weapon, throws or strikes in between has to begin again.
function W.reload(player, slot)
	local s = infantry[player]
	local w = s and s.w[slot]
	if not w or s.slot ~= slot or s.reserve[slot] <= 0 or s.mag[slot] >= w.mag or s.ready[slot] > os.clock() then
		return
	end
	s.turn[slot] += 1
	local turn = s.turn[slot]
	local char = player.Character
	if char then
		char:SetAttribute("Loading", true)
	end
	local function put(n: number)
		n = math.min(n, w.mag - s.mag[slot], s.reserve[slot])
		s.mag[slot] += n
		s.reserve[slot] -= n
		player:SetAttribute("Mag" .. slot, s.mag[slot])
		player:SetAttribute("Reserve" .. slot, s.reserve[slot])
	end
	local function done()
		if char then
			char:SetAttribute("Loading", nil)
		end
	end
	if w.load == "shell" then
		local each = w.reload / (w.mag + 1)
		s.ready[slot] = os.clock() + each * (w.mag - s.mag[slot] + 1)
		local function more()
			if infantry[player] ~= s or s.turn[slot] ~= turn then
				return
			end
			put(1)
			if s.mag[slot] < w.mag and s.reserve[slot] > 0 then
				task.delay(each, more)
			else
				s.ready[slot] = 0
				done()
			end
		end
		task.delay(each * 1.6, more)
		return
	end
	s.ready[slot] = os.clock() + w.reload
	task.delay(w.reload, function()
		if infantry[player] == s and s.turn[slot] == turn then
			put(w.mag)
			done()
		end
	end)
end
-- the hands are needed for something else
function W.halt(player)
	local s = infantry[player]
	for i = 1, if s then 3 else 0 do
		if s.ready[i] > os.clock() then
			s.turn[i] += 1
			s.ready[i] = 0
		end
	end
	if player.Character then
		player.Character:SetAttribute("Loading", nil)
	end
end

-- the soldier behind a request, if the request could really come from where he stands
W.quiet = 0 -- server time before which nobody may fire: the countdown of a battle
local function soldier(player, origin, dir)
	local s = infantry[player]
	if workspace:GetServerTimeNow() < W.quiet - 0.25 then
		return nil
	end
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (s and head and hum) or Vehicles.byPlayer[player] or not player:GetAttribute("Side") or hum.Health <= 0 or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or not (dir.Magnitude > 0.5 and dir.Magnitude < 1.5) or not ((origin - head.Position).Magnitude <= 14) then
		return nil
	end
	return s, char, head
end

W.soldier = soldier

-- Fresh soldiers cannot be hurt for a moment, unless they attack first (Config.SHIELD).
function W.shield(player, seconds: number?)
	player:SetAttribute("Shield", if seconds then workspace:GetServerTimeNow() + seconds else nil)
end
function W.shielded(player): boolean
	return (player:GetAttribute("Shield") or 0) > workspace:GetServerTimeNow()
end

function W.infantryFire(player, slot, origin, dir, targetId)
	local s = soldier(player, origin, dir)
	local w = s and s.w[slot]
	if not s or not w then
		return
	end
	local now = os.clock()
	local gap = 60 / w.rpm
	if w.load == "shell" and s.mag[slot] > 0 and now < s.ready[slot] and slot == s.slot then
		W.halt(player) -- what is in the tube is ready to go
	end
	if s.mag[slot] <= 0 or now < s.ready[slot] or slot ~= s.slot or now < s.cool[slot] - gap * 0.4 then
		return
	end
	dir = dir.Unit
	local target
	if w.kind == "missile" then -- needs a real lock on an enemy aircraft
		target = type(targetId) == "number" and Vehicles.list[targetId]
		if not target or target.team == player:GetAttribute("Side") or not W.seesFrom(CFrame.lookAt(origin, origin + dir), w, target) then
			return
		end
	end
	W.shield(player)
	if w.burst then
		s.run[slot] = if now - (s.shotAt or 0) > gap * 3 then 1 else s.run[slot] % w.burst + 1
	end
	s.shotAt = now
	s.cool[slot] = math.max(now, s.cool[slot]) + gap + (if w.burst and s.run[slot] == w.burst then w.pause else 0)
	s.mag[slot] -= 1
	player:SetAttribute("Mag" .. slot, s.mag[slot])
	if target then
		if target.crew[1] then
			Net.Event:FireClient(target.crew[1], "Launch", 0, w.seeker)
		end
		target.threat = now
		W.launch(nil, player, w, origin + dir * 3, dir, Vector3.zero, target, nil)
	else
		for _ = 1, w.pellets or 1 do
			W.shoot(nil, player, w, origin, dir, Vector3.zero)
		end
	end
	if s.mag[slot] == 0 then
		W.reload(player, slot)
	end
end

-- grenades are real bodies: thrown, bounced and rolled by the physics engine until the fuse ends
local thrown = 0
local function lob(char, from: Vector3, dir: Vector3, w, size: Vector3, color: Color3, shape)
	-- never through a wall the thrower is leaning on
	rp.FilterDescendantsInstances = { char }
	local wall = workspace:Raycast(from, dir * 3.4, rp)
	local p = Instance.new("Part")
	p.Name = "Grenade"
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Metal
	p.CustomPhysicalProperties = PhysicalProperties.new(4, 0.6, 0.34, 1, 1)
	p.CollisionGroup = "Grenade"
	p.CFrame = CFrame.new(if wall then from + dir * math.max(wall.Distance - 0.6, 0) else from + dir * 3)
	p.AssemblyLinearVelocity = dir * w.speed + Vector3.new(0, 14, 0) + (char.PrimaryPart :: BasePart).AssemblyLinearVelocity * 0.7
	p.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
	p.Parent = workspace
	pcall(p.SetNetworkOwner, p, nil)
	return p
end

-- kind: "Frag" = whatever explosive the loadout holds, "Smoke"
function W.throw(player, kind, origin, dir)
	local s, char, head = soldier(player, origin, dir)
	local now = os.clock()
	if not s or (kind ~= "Frag" and kind ~= "Smoke") or now - s.threw < 0.8 or thrown >= 40 then
		return
	end
	local count = if kind == "Frag" then "frags" else "smokes"
	if kind == "Frag" and s.boom == "Satchel" and #s.charges > 0 then
		s.threw = now
		W.detonate(player)
		return
	end
	if s[count] <= 0 then
		return
	end
	W.shield(player)
	W.halt(player)
	s.threw = now
	s[count] -= 1
	player:SetAttribute(if kind == "Frag" then "Frags" else "Smokes", s[count])
	dir = dir.Unit
	local killer = killerOf(nil, player)
	if kind == "Frag" and s.boom == "Impact" then
		local from = head.Position
		rp.FilterDescendantsInstances = { char }
		local wall = workspace:Raycast(from, dir * 3, rp)
		W.shoot(nil, player, Weapons.Impact, if wall then from else from + dir * 2, (dir + Vector3.new(0, 0.12, 0)).Unit, Vector3.zero, nil, true)
		return
	elseif kind == "Frag" and s.boom == "Satchel" then
		W.place(player, s, char, head, dir)
		return
	end
	local w = Weapons[kind]
	local p = lob(char, head.Position, dir, w, Vector3.one * 0.55, if kind == "Frag" then Color3.fromRGB(62, 74, 48) else Color3.fromRGB(150, 156, 158), Enum.PartType.Ball)
	thrown += 1
	task.delay(w.fuse, function()
		thrown -= 1
		if not p.Parent then
			return
		end
		local pos = p.Position
		if kind == "Frag" then
			p:Destroy()
			explode(pos + Vector3.new(0, 0.5, 0), w, killer, Vector3.yAxis)
		else
			Net.Event:FireAllClients("SmokeCloud", pos)
			task.delay(16, p.Destroy, p)
		end
	end)
end

-- a satchel charge sticks to what is in front of the soldier: a wall, the ground, a tank
function W.place(player, s, char, head, dir: Vector3)
	rp.FilterDescendantsInstances = { char }
	local from = head.Position
	local hit = workspace:Raycast(from, dir * 9, rp) or workspace:Raycast(from + dir * 5, Vector3.new(0, -12, 0), rp)
	local at, up = from + dir * 4 - Vector3.new(0, 4, 0), Vector3.yAxis
	if hit then
		at, up = hit.Position + hit.Normal * 0.4, hit.Normal
	end
	local p = Instance.new("Part")
	p.Name = "Satchel"
	p.Size = Vector3.new(1.7, 0.8, 1.3)
	p.Color, p.Material = Color3.fromRGB(150, 132, 84), Enum.Material.Fabric
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = CFrame.lookAt(at, at + up) * CFrame.Angles(-math.pi / 2, 0, 0)
	local rec = hit and Vehicles.fromPart(hit.Instance)
	if rec then
		local j = Instance.new("WeldConstraint")
		j.Part0, j.Part1 = rec.root, p
		j.Parent = p
	else
		p.Anchored = true
	end
	local light = Instance.new("Part")
	light.Name = "Light"
	light.Size, light.Color, light.Material = Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(255, 60, 50), Enum.Material.Neon
	light.CanCollide, light.CanQuery, light.CanTouch, light.Massless, light.Anchored = false, false, false, true, p.Anchored
	light.CFrame = p.CFrame * CFrame.new(0, 0.5, 0)
	if rec then
		local j = Instance.new("WeldConstraint")
		j.Part0, j.Part1 = p, light
		j.Parent = light
	end
	light.Parent = p
	p.Parent = workspace
	table.insert(s.charges, p)
	player:SetAttribute("Charges", #s.charges)
	Net.Event:FireAllClients("Clang", at, false)
end
function W.detonate(player)
	local s = infantry[player]
	if not s then
		return
	end
	local list = s.charges
	s.charges = {}
	player:SetAttribute("Charges", 0)
	for i, p in list do
		task.delay((i - 1) * 0.15, function()
			if p.Parent then
				local pos = p.Position
				p:Destroy()
				if player.Parent then
					explode(pos, Weapons.Satchel, killerOf(nil, player), Vector3.yAxis)
				end
			end
		end)
	end
end

-- cold steel: whoever stands within reach in front. From behind it is over at once.
local reach = OverlapParams.new()
reach.FilterType = Enum.RaycastFilterType.Exclude
function W.melee(player, origin, dir)
	local s, char, head = soldier(player, origin, dir)
	if not s then
		return
	end
	local w = Weapons[s.melee]
	local now = os.clock()
	if now - s.struck < w.swing * 0.9 then
		return
	end
	s.struck = now
	W.shield(player)
	dir = dir.Unit
	Net.Event:FireAllClients("Swing", player.UserId)
	local side, from = player:GetAttribute("Side"), head.Position
	local best, dist, his
	local function man(c, team, who)
		local root, hum = c and c.PrimaryPart, c and c:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or team == side or team == nil then
			return
		end
		local to = root.Position + Vector3.new(0, 0.8, 0) - from
		if to.Magnitude < (dist or w.range) and (to.Magnitude < 3 or to.Unit:Dot(dir) > 0.62) then
			best, dist, his = c, to.Magnitude, who
		end
	end
	for _, p in Players:GetPlayers() do
		if p ~= player and not Vehicles.byPlayer[p] then
			man(p.Character, p:GetAttribute("Side"), p)
		end
	end
	for c, bot in W.soldiers do
		man(c, bot.team, bot)
	end
	rp.FilterDescendantsInstances = { char, best }
	if best then
		local root = best.PrimaryPart
		if workspace:Raycast(from, root.Position - from, rp) == nil then -- no stabbing through walls
			if typeof(his) == "Instance" and W.shielded(his) then
				return
			end
			local behind = root.CFrame.LookVector:Dot(dir) > 0.35
			local hum = best:FindFirstChildOfClass("Humanoid")
			local dmg = w.dmg * (if behind then 2 else 1)
			blame(hum, w.name, killerOf(nil, player))
			hum:TakeDamage(dmg)
			Net.Event:FireClient(player, "Hit", dmg, "flesh", hum.Health <= 0)
			table.insert(impacts, { root.Position, -dir, "flesh", 0.3 })
			return
		end
	end
	rp.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(from, dir * w.range, rp)
	if hit then
		local rec = Vehicles.fromPart(hit.Instance)
		if rec then
			if rec.team ~= side then
				Vehicles.damage(rec, w.dmg * 0.15, { pos = hit.Position, dir = dir, pen = w.pen, killer = killerOf(nil, player), weapon = w.name })
			end
		elseif not W.strike(hit.Instance, w.dmg, killerOf(nil, player), hit.Position, w) then
			wreck(killerOf(nil, player), Destruction.hit, hit.Instance, w.dmg * 0.6, dir * 10, hit.Position)
		end
		Net.Event:FireAllClients("Clang", hit.Position, rec ~= nil)
	end
end

-- which weapon is in his hands, so that everybody else sees it too
function W.holding(player, slot)
	local s = infantry[player]
	local char = player.Character
	if s and char and type(slot) == "number" and (slot == 4 or (slot <= 3 and s.held[slot])) then
		if slot ~= s.slot then
			W.halt(player)
			s.slot = slot
		end
		char:SetAttribute("Held", if slot == 4 then "Hammer" else s.held[slot])
	end
end

-- down behind a wall, or sliding across the ground: others see it by this
function W.low(player, how)
	local char = player.Character
	if char and infantry[player] then
		char:SetAttribute("Low", if how == 1 or how == 2 then how else nil)
	end
end

-- a gesture: everybody sees it, and it ends when he moves or fights
function W.emote(player, id)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	elseif id == nil then
		char:SetAttribute("Emote", nil)
		return
	end
	local it = type(id) == "string" and Gear.ITEMS["emote:" .. id]
	if not it or hum.Health <= 0 or Vehicles.byPlayer[player] or not Profile.has(player, it.key) or os.clock() - (char:GetAttribute("EmoteAt") or 0) < 0.6 then
		return
	end
	local at = os.clock()
	char:SetAttribute("EmoteAt", at)
	char:SetAttribute("Emote", id)
	task.delay(it.time, function()
		if char.Parent and char:GetAttribute("EmoteAt") == at then
			char:SetAttribute("Emote", nil)
		end
	end)
end

Net.Fire.OnServerEvent:Connect(function(player, slot, origin, dir)
	if type(slot) ~= "number" then
		return
	end
	local rec = Vehicles.byPlayer[player]
	if rec then
		if rec.crew[1] == player then
			W.request(rec, player, slot, origin, dir)
		end
	else
		W.infantryFire(player, slot, origin, dir)
	end
end)

-- reliable path: missiles, bombs, countermeasures, wire guidance updates
function W.action(player, op, ...)
	local rec = Vehicles.byPlayer[player]
	if op == "Reload" then
		local slot = ...
		if type(slot) == "number" then
			W.reload(player, slot)
		end
	elseif op == "Halt" then
		W.halt(player)
	elseif op == "Throw" then
		W.throw(player, ...)
	elseif op == "Hold" then
		W.holding(player, (...))
	elseif op == "Melee" then
		W.halt(player)
		W.melee(player, ...)
	elseif op == "Low" then
		W.low(player, (...))
	elseif op == "Emote" then
		W.emote(player, (...))
	elseif op == "Launch" and not rec then
		local slot, origin, dir, target = ...
		if type(slot) == "number" then
			W.infantryFire(player, slot, origin, dir, target)
		end
	elseif rec and rec.crew[1] == player then
		if op == "Launch" then
			local slot, origin, dir, target, point = ...
			if type(slot) == "number" then
				W.request(rec, player, slot, origin, dir, if type(target) == "number" then target else nil, point)
			end
		elseif op == "Flares" then
			W.flares(rec)
			W.smokeScreen(rec)
		elseif op == "Guide" then
			local origin, dir = ...
			if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude > 0.5 and dir.Magnitude < 1.5 and (origin - rec.root.Position).Magnitude < 90 then
				W.aimMissiles(rec, origin, dir.Unit)
			end
		end
	end
end

function W.aimMissiles(rec, origin, dir)
	for _, m in missiles do
		if m.rec == rec and m.w.seeker == "wire" then
			m.aim = { origin, dir }
		end
	end
end

Players.PlayerRemoving:Connect(W.disarm)

Destruction.onFuel = function(pos)
	Net.Event:FireAllClients("Explosion", pos, 46, "ground", "fuel")
	W.blast(pos, 46, 420, nil, "Fuel explosion")
end

return W
