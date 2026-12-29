--!nonstrict
--!native
-- Effects that belong to a vehicle: afterburners, vapour, contrails, exhaust, dust,
-- nav lights, battle damage and engine sound.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Factory = require(script.Parent.Factory)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Settings = require(script.Parent.Settings)
local S = Config.STUDS_PER_M
local X = {}
local rgb, clamp = Color3.fromRGB, math.clamp
local seq, hue = Fx.seq, Fx.hue
X.humidity = 0.5
X.wet = false
X.night = 0
X.dim = 0 -- how grey the weather is

local DUST = { Grass = rgb(164, 150, 123), LeafyGrass = rgb(152, 143, 117), Ground = rgb(173, 150, 119), Mud = rgb(121, 105, 85), Sand = rgb(244, 220, 173), Sandstone = rgb(226, 184, 143), Snow = rgb(250, 250, 250), Ice = rgb(250, 250, 250), Rock = rgb(170, 166, 157), Slate = rgb(157, 155, 150), Asphalt = rgb(148, 146, 141), Concrete = rgb(202, 197, 188), Water = rgb(250, 250, 250) }

local function flame()
	-- unit-length plume with shock diamonds; scaled per frame
	return Factory.prop("plume", function(M, _, V)
		if M.simple then -- single stretched balls, because these are resized every frame
			M:node("inner", V(0, 0, 0))
			M:mat("burner"):ball(V(0, 0, 0.5), 0.5, 0.5, 0.5)
			M:node("outer", V(0, 0, 0))
			M:mat("burner"):ball(V(0, 0, 0.5), 0.9, 0.9, 0.5)
			return
		end
		M:node("inner", V(0, 0, 0))
		M:mat("burner"):lathe(V(0, 0, 0), V(0, 0, 1), { { 0, 0.62 }, { 0.08, 0.72 }, { 0.2, 0.42 }, { 0.32, 0.6 }, { 0.46, 0.3 }, { 0.58, 0.44 }, { 0.72, 0.16 }, { 0.84, 0.2 }, { 1, 0.02 } }, 14)
		M:node("outer", V(0, 0, 0))
		M:mat("burner"):lathe(V(0, 0, 0), V(0, 0, 1), { { 0, 0.92 }, { 0.12, 1.04 }, { 0.4, 0.86 }, { 0.75, 0.42 }, { 1, 0.04 } }, 14)
	end)
end

local function mount(view, cf: CFrame)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size = Vector3.one * 0.2
	p.CFrame = cf
	p.Parent = view.holder
	return p
end

local function start(view)
	local fx = { t = 0, seed = math.random() * 50 }
	view.fx = fx
	local hull = mount(view, view.cf)
	fx.hull = hull
	fx.engine = Audio.engine(view.d, hull)
	local d = view.d
	local function att(name)
		local a = view.template.attach[name]
		if not a then
			return nil
		end
		local at = Instance.new("Attachment")
		local p = Vector3.new(a.pos.x, a.pos.y, a.pos.z) * S + view.rig.offset
		local dir = Vector3.new(a.dir.x, a.dir.y, a.dir.z)
		-- +Y of the attachment points along the exhaust
		local side = if math.abs(dir.Y) > 0.95 then Vector3.xAxis else dir:Cross(Vector3.yAxis).Unit
		at.CFrame = CFrame.fromMatrix(p, side, dir)
		at.Parent = hull
		return at, a
	end
	-- damage smoke and fire live on the hull of everything
	fx.smoke = Fx.emitter(hull, { tex = Fx.TEX.puff, color = hue(rgb(58, 56, 66), rgb(128, 128, 140)), size = seq(2.4, 8, 14), alpha = seq(0.3, 0.5, 1), life = { 1.6, 3.4 }, speed = { 3, 9 }, spread = 30, drag = 1, acc = Vector3.new(0, 7, 0), rate = 1, on = false })
	fx.fire = Fx.emitter(hull, { tex = Fx.TEX.fire, color = hue(rgb(255, 228, 110), rgb(255, 128, 34), rgb(210, 50, 24)), size = seq(3.4, 4.4, 1), alpha = seq(0.15, 0.3, 1), life = { 0.35, 0.8 }, speed = { 5, 15 }, spread = 24, drag = 1, acc = Vector3.new(0, 14, 0), light = 0.9, bright = 5, rate = 1, on = false })
	fx.stump = Instance.new("Attachment")
	fx.stump.Parent = hull
	if d.air then
		fx.stumpFire = Fx.emitter(fx.stump, { tex = Fx.TEX.fire, color = hue(rgb(255, 226, 140), rgb(255, 128, 40), rgb(210, 50, 24)), size = seq(3, 5, 1), alpha = seq(0.05, 0.25, 1), life = { 0.3, 0.7 }, speed = { 4, 12 }, spread = 30, drag = 1, light = 0.9, bright = 5, rate = 46 * Settings.q().fx, on = false })
		fx.stumpSmoke = Fx.emitter(fx.stump, { tex = Fx.TEX.puff, color = hue(rgb(58, 56, 66), rgb(128, 128, 140)), size = seq(2.4, 9, 15), alpha = seq(0.2, 0.45, 1), life = { 1.8, 3.6 }, speed = { 2, 7 }, spread = 24, drag = 1, acc = Vector3.new(0, 5, 0), rate = 30 * Settings.q().fx, on = false })
		fx.leak = Fx.emitter(hull, { tex = Fx.TEX.puff, color = hue(rgb(240, 244, 248)), size = seq(0.8, 2.4, 4), alpha = seq(0.45, 0.7, 1), life = { 0.8, 1.6 }, speed = { 0, 3 }, spread = 8, drag = 1, rate = 40 * Settings.q().fx, on = false })
	end
	if d.class == "jet" then
		fx.plumes = {}
		for _, side in { "R", "L" } do
			local a = view.template.attach["nozzle" .. side]
			if a then
				local pl = { side = side, r = (a.radius or 0.36) * S, parts = {} }
				for i, q in Factory.clone(flame(), view.holder) do
					q.part.Color = if i % 2 == 1 then rgb(255, 214, 170) else rgb(255, 126, 52)
					q.part.CastShadow = false
					q.size = q.part.Size
					table.insert(pl.parts, q)
				end
				local at = att("nozzle" .. side)
				pl.light = Instance.new("PointLight")
				pl.light.Color, pl.light.Range, pl.light.Shadows, pl.light.Brightness = rgb(255, 150, 80), 40, false, 0
				pl.light.Parent = at
				pl.haze = Fx.emitter(at, { tex = Fx.TEX.smoke, color = hue(rgb(96, 92, 88), rgb(140, 138, 136)), size = seq(pl.r * 1.4, pl.r * 5), alpha = seq(0.88, 1), life = { 0.25, 0.6 }, speed = { 60, 100 }, spread = 4, rate = 14 * Settings.q().fx, on = false })
				-- contrail
				local b = Instance.new("Attachment")
				b.Position = at.Position + Vector3.new(0, -2.4, 0)
				b.Parent = hull
				pl.trail = Instance.new("Trail")
				pl.trail.Attachment0, pl.trail.Attachment1, pl.trail.FaceCamera, pl.trail.Lifetime, pl.trail.Enabled = at, b, true, 7, false
				pl.trail.Transparency, pl.trail.WidthScale, pl.trail.LightInfluence, pl.trail.MinLength = seq(1, 0.55, 0.72, 0.9, 1), seq(0.6, 1.8, 3.2, 4.4), 1, 4
				pl.trail.Parent = hull
				table.insert(fx.plumes, pl)
			end
		end
	end
	if d.air then
		fx.tips = {}
		for _, side in { "R", "L" } do
			local at, a = att("tip" .. side)
			if at then
				local lamp = Instance.new("Part")
				lamp.Shape = Enum.PartType.Ball
				lamp.Size = Vector3.one * 0.42
				lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = true, false, false, false, false
				lamp.Material = Enum.Material.Neon
				lamp.Color = if a.nav == "green" or side == "R" then rgb(60, 255, 120) else rgb(255, 48, 40)
				lamp.Parent = view.holder
				local pl = Instance.new("PointLight")
				pl.Color, pl.Range, pl.Brightness, pl.Shadows = lamp.Color, 14, 2, false
				pl.Parent = lamp
				local tip = { lamp = lamp, at = at }
				if d.class == "jet" then
					local b = Instance.new("Attachment")
					b.Position = at.Position + Vector3.new(0, 0.45, 0)
					b.Parent = hull
					tip.trail = Instance.new("Trail")
					tip.trail.Attachment0, tip.trail.Attachment1, tip.trail.FaceCamera, tip.trail.Lifetime, tip.trail.Enabled = at, b, true, 0.8, false
					tip.trail.Transparency, tip.trail.WidthScale, tip.trail.LightInfluence, tip.trail.MinLength = seq(0.45, 0.7, 1), seq(1, 1.8, 2.6), 1, 0.4
					tip.trail.Parent = hull
				end
				tip.wing = "wing" .. side
				table.insert(fx.tips, tip)
			end
		end
	end
	if d.class == "jet" then
		-- condensation over the wing roots, plus the transonic cone
		fx.vapour = {}
		for s = -1, 1, 2 do
			local at = Instance.new("Attachment")
			at.CFrame = CFrame.new(s * 2.1 * S, 0.7 * S, 1.2 * S) * CFrame.Angles(math.rad(90), 0, 0)
			at.Parent = hull
			table.insert(fx.vapour, Fx.emitter(at, { tex = Fx.TEX.puff, color = hue(rgb(246, 249, 252)), size = seq(3.4, 7, 5), alpha = seq(0.62, 0.72, 1), life = { 0.05, 0.13 }, speed = { 4, 26 }, spread = 16, rate = 110 * Settings.q().fx, on = false }))
		end
		local ringAt = Instance.new("Attachment")
		ringAt.Position = Vector3.new(0, 0, 3 * S)
		ringAt.Parent = hull
		fx.cone = Fx.emitter(ringAt, { tex = Fx.TEX.puff, color = hue(rgb(248, 250, 252)), size = seq(10, 24, 30), alpha = seq(0.72, 0.66, 1), life = { 0.06, 0.12 }, speed = { 8, 50 }, spread = 180, rate = 130 * Settings.q().fx, on = false })
	elseif d.class == "heli" then
		fx.wash = mount(view, view.cf)
		fx.washE = Fx.emitter(fx.wash, { tex = Fx.TEX.puff, size = seq(3, 11, 17), alpha = seq(0.5, 0.7, 1), life = { 0.8, 1.9 }, speed = { 26, 54 }, spread = 90, drag = 2.2, rate = 30 * Settings.q().fx, on = false, acc = Vector3.new(0, 4, 0) })
		fx.washE.Shape = Enum.ParticleEmitterShape.Disc
		fx.washE.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		fx.wash.Size = Vector3.new(26, 0.4, 26)
	elseif d.boat then
		-- foam ribbon astern, wash from the screws, spray thrown out by the bow
		fx.spray, fx.wash = {}, {}
		local q = Settings.q().fx
		local beam = view.template.bounds.w * S
		local wr, wl = att("wakeR"), att("wakeL")
		if wr and wl then
			fx.wake = Instance.new("Trail")
			fx.wake.Attachment0, fx.wake.Attachment1, fx.wake.Lifetime, fx.wake.Enabled = wr, wl, 4.5, false
			fx.wake.Color = hue(rgb(236, 244, 246), rgb(190, 212, 218))
			fx.wake.Transparency, fx.wake.WidthScale = seq(0.35, 0.6, 0.82, 1), seq(1, 1.7, 2.5, 3.2)
			fx.wake.LightInfluence, fx.wake.MinLength = 1, 2
			fx.wake.Parent = hull
			for _, at in { wr, wl } do
				table.insert(fx.wash, Fx.emitter(at, { tex = Fx.TEX.puff, color = hue(rgb(240, 246, 248), rgb(214, 228, 232)), size = seq(beam * 0.16, beam * 0.5, beam * 0.7), alpha = seq(0.25, 0.55, 1), life = { 0.5, 1.3 }, speed = { 5, 16 }, spread = 26, drag = 1.4, rate = 30 * q, on = false, acc = Vector3.new(0, -9, 0) }))
			end
		end
		for _, s in { "bowR", "bowL" } do
			local at = att(s)
			if at then
				table.insert(fx.spray, Fx.emitter(at, { tex = Fx.TEX.puff, color = hue(rgb(244, 248, 250)), size = seq(0.6, 2.4, 3.6), alpha = seq(0.2, 0.5, 1), life = { 0.35, 0.9 }, speed = { 12, 30 }, spread = 22, drag = 1, rate = 40 * q, on = false, acc = Vector3.new(0, -46, 0) }))
			end
		end
	else
		fx.dust = {}
		for s = -1, 1, 2 do
			local at = Instance.new("Attachment")
			at.CFrame = CFrame.new(s * 1.35 * S, view.rig.offset.Y + 0.3, view.rig.wheels[1].z * -0.5 + 2 * S)
			at.Parent = hull
			table.insert(fx.dust, Fx.emitter(at, { tex = Fx.TEX.puff, size = seq(1.4, 5.5, 9), alpha = seq(0.45, 0.66, 1), life = { 0.8, 2.3 }, speed = { 3, 9 }, spread = 40, drag = 1.6, rate = 20, on = false, acc = Vector3.new(0, 2, 0) }))
		end
	end
	for _, n in { "exhaust", "exhaustR", "exhaustL" } do
		local at = att(n)
		if at then
			fx.exhaust = fx.exhaust or {}
			table.insert(fx.exhaust, Fx.emitter(at, { tex = Fx.TEX.smoke, color = hue(rgb(58, 54, 50), rgb(128, 124, 120)), size = seq(0.6, 3, 5), alpha = seq(0.55, 0.78, 1), life = { 0.5, 1.4 }, speed = { 5, 13 }, spread = 12, drag = 1.8, acc = Vector3.new(0, 5, 0), rate = 12 }))
		end
	end
	if not d.air then -- headlights
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.new(0, view.rig.offset.Y + (if d.boat then d.turretY + 1 else 1.1) * S, view.template.bounds.z0 * S + view.rig.offset.Z)
		at.Parent = hull
		local sl = Instance.new("SpotLight")
		sl.Face, sl.Range, sl.Angle, sl.Brightness, sl.Shadows, sl.Enabled = Enum.NormalId.Front, 60, 74, 5, false, false
		sl.Color = rgb(255, 238, 206)
		local lampPart = mount(view, view.cf)
		sl.Parent = lampPart
		fx.head = { part = lampPart, light = sl, off = CFrame.new(at.Position) }
	end
end

local down = RaycastParams.new()
down.FilterType = Enum.RaycastFilterType.Exclude
down.CollisionGroup = "Vehicle"

local function enable(e, on: boolean)
	if e.Enabled ~= on then
		e.Enabled = on
	end
end

-- property writes are what cost: skip the ones nobody could see change
local function rate(e, v: number)
	local old = e.Rate
	if math.abs(old - v) > 0.08 * math.max(old, 1) then
		e.Rate = v
	end
end
local P, C = {}, {}
function X.update(view, dt: number, fp: boolean)
	if not view.ready then
		return 0
	end
	if not view.fx then
		start(view)
	end
	local fx, d = view.fx, view.d
	fx.t += dt
	local n = 1
	P[1], C[1] = fx.hull, view.cf
	local speed = view.vel.Magnitude
	local dist = view.dist or 0
	local burner = 0
	local thr = view.throttle
	if d.class == "jet" then
		burner = if view.dead or (view.model:GetAttribute("engine") or 1) <= 0.02 then 0 else clamp((thr - 0.9) / 0.2, 0, 1)
	end
	if view.seen == false then
		-- off screen: only the sound and the smoke trail matter
		local frac = (view.model:GetAttribute("Health") or 1) / (view.model:GetAttribute("MaxHealth") or 1)
		enable(fx.smoke, view.down or frac < 0.5 or view.model:GetAttribute("Fire") == true)
		if view.dead then
			view:scorch()
		end
		if dist < 5000 then
			fx.hull.CFrame = view.cf
			Audio.updateEngine(fx.engine, { pos = view.pos, vel = view.vel, look = view.cf.LookVector, rpm = clamp(view.rpm, 0, 1), burner = burner, speed = speed, own = view.own, dead = view.dead or (view.model:GetAttribute("Pilot") or 0) == 0 and not d.air }, dt)
			if d.class == "jet" and Audio.flyby(view, dt) then
				Fx.shake(nil, 0.35)
			end
		end
		return burner
	end
	if d.class == "jet" then
		for _, pl in fx.plumes do
			local cf = view:point("nozzle" .. pl.side)
			local on = burner > 0.02
			local flick = 0.93 + 0.07 * math.noise(fx.t * 40, fx.seed) * 2
			if cf then
				local len = (2.6 + 6.2 * burner) * pl.r * 2.0 * flick
				local w = pl.r * (0.94 + 0.08 * burner)
				for i, q in pl.parts do
					local k = if i % 2 == 1 then 0.72 else 1
					if on ~= q.on then
						q.on = on
						q.part.Transparency = if not on then 1 elseif i % 2 == 1 then 0.24 else 0.72
					end
					if on then
						local size = Vector3.new(q.size.X / S * w, q.size.Y / S * w, q.size.Z / S * len * k)
						q.part.Size = size
						n += 1
						P[n], C[n] = q.part, cf * CFrame.new(0, 0, -size.Z / 2) * CFrame.Angles(0, math.pi, 0)
					end
				end
			end
			local glow = on and dist < 900
			if glow ~= pl.glow then
				pl.glow = glow
				pl.light.Enabled = glow
				pl.light.Brightness = 6.5
			end
			enable(pl.haze, not view.dead and thr > 0.15 and dist < 700)
			enable(pl.trail, not view.dead and view.pos.Y > 1500 and speed > 170)
		end
		local g = math.abs(view.g)
		local q = clamp(speed / d.vc, 0, 1.6)
		local moist = 0.6 + X.humidity * 0.8
		local vap = (g * moist * math.min(q, 1.1) > 5.2 or (view.alpha > math.rad(17) and speed > 130 and moist > 0.8)) and not view.dead
		for _, e in fx.vapour do
			enable(e, vap and not fp)
		end
		for _, t in fx.tips do
			if t.trail then
				enable(t.trail, g * moist > 3.6 and speed > 140 and not view.dead)
			end
		end
		local mach = speed / Config.SOUND_SPEED
		enable(fx.cone, mach > 0.955 and mach < 1.035 and view.pos.Y < 1600 and moist > 0.75 and not fp)
	elseif d.class == "heli" then
		down.FilterDescendantsInstances = { view.model }
		fx.scan = (fx.scan or 0) - dt
		if fx.scan <= 0 then
			fx.scan = 0.12
			local h = dist < 900 and workspace:Raycast(view.pos, Vector3.new(0, -70, 0), down)
			fx.ground = h
			if h then
				fx.wash.CFrame = CFrame.new(h.Position + Vector3.new(0, 0.6, 0))
				fx.washE.Color = hue(DUST[h.Material.Name] or DUST.Ground)
				fx.washE.Rate = 46 * Settings.q().fx * (1 - h.Distance / 70)
			end
			enable(fx.washE, h ~= nil and h ~= false and view.rpm > 0.6 and not (X.wet and h.Material ~= Enum.Material.Water))
		end
	else
		if d.boat then
			local k = clamp(speed / d.vmax, 0, 1.2)
			local afloat = not view.dead and dist < 1400 and view.pos.Y < view.sea + 9
			if fx.wake then
				fx.wake.Enabled = afloat and k > 0.12
			end
			for _, e in fx.wash do
				enable(e, afloat and dist < 800 and (k > 0.08 or thr > 0.1))
				rate(e, (8 + 34 * math.max(k, thr * 0.6)) * Settings.q().fx)
			end
			for _, e in fx.spray do
				enable(e, afloat and dist < 700 and k > 0.25)
				rate(e, 60 * k * k * Settings.q().fx)
			end
		end
		fx.scan = (fx.scan or 0) - dt
		if fx.scan <= 0 and fx.dust then
			fx.scan = 0.2
			down.FilterDescendantsInstances = { view.model }
			local h = dist < 700 and speed > 5 and workspace:Raycast(view.pos, Vector3.new(0, -9, 0), down)
			for _, e in fx.dust do
				if h then
					local name = h.Material.Name
					e.Color = hue(DUST[name] or DUST.Ground)
					local loose = if name == "Asphalt" or name == "Concrete" then 0.16 elseif name == "Sand" or name == "Snow" then 1.6 else 1
					e.Rate = clamp(speed / 30, 0, 1.4) * 26 * loose * Settings.q().fx * (if X.wet and name ~= "Snow" then 0.15 else 1)
				end
				enable(e, h ~= nil and h ~= false)
			end
		end
		local lit = X.night > 0.4 and not view.dead and (view.model:GetAttribute("Pilot") or 0) ~= 0
		enable(fx.head.light, lit and dist < 500)
		n += 1
		P[n], C[n] = fx.head.part, view.cf * fx.head.off
	end
	if fx.exhaust then
		for _, e in fx.exhaust do
			enable(e, not view.dead and dist < 600 and (view.model:GetAttribute("Pilot") or 0) ~= 0 and not (fp and d.air))
			rate(e, (5 + 20 * thr) * Settings.q().fx)
		end
	end
	if fx.tips then
		local lit = dist < 1600 and not view.dead
		if lit ~= fx.navLit then
			fx.navLit = lit
			for _, t in fx.tips do
				t.lamp.Transparency = if lit then 0 else 1
				t.lamp.PointLight.Enabled = lit and X.night > 0.2
			end
		end
		for _, t in if lit then fx.tips else {} do
			n += 1
			P[n], C[n] = t.lamp, CFrame.new((view.cf * t.at.CFrame).Position)
			if view.lost and view.lost[t.wing] and t.lamp.Transparency < 1 then
				t.lamp.Transparency = 1
				t.lamp.PointLight.Enabled = false
			end
		end
	end
	-- battle damage: grey smoke when shot about, flames only when something really burns,
	-- a white trail from holed tanks, and fire out of the stump where a wing used to be
	local m = view.model
	local frac = (m:GetAttribute("Health") or 1) / (m:GetAttribute("MaxHealth") or 1)
	local engine = m:GetAttribute("engine") or 1
	local fuel = m:GetAttribute("fuel") or 1
	local burning = m:GetAttribute("Fire") == true
	local cold = m:GetAttribute("Cold") == true or view.sunk == true
	local hurt = math.min(frac, engine + 0.2)
	enable(fx.smoke, (view.dead and not view.sunk) or burning or view.down or hurt < 0.5)
	enable(fx.fire, (view.dead and not cold) or burning)
	if fx.smoke.Enabled then
		rate(fx.smoke, (if view.dead or burning then 26 else 7 + clamp(0.5 - hurt, 0, 0.5) * 34) * Settings.q().fx)
		rate(fx.fire, 40 * Settings.q().fx)
	end
	if d.air then
		enable(fx.leak, fuel < 0.7 and not view.dead and speed > 40 and dist < 2600)
	end
	local wound = view.wounds and view.wounds[#view.wounds]
	if wound ~= fx.wound then
		fx.wound = wound
		if wound then
			fx.stump.Position = wound
		end
	end
	if fx.stumpFire then
		enable(fx.stumpFire, wound ~= nil and dist < 2600)
		enable(fx.stumpSmoke, wound ~= nil)
	end
	if view.dead then
		view:scorch()
	end
	if dist < 2600 then
		view:tear()
	end
	-- engine note
	local rpm = if d.class == "jet" then clamp(view.rpm, 0, 1) else view.rpm
	Audio.updateEngine(fx.engine, { pos = view.pos, vel = view.vel, look = view.cf.LookVector, rpm = rpm, burner = burner, speed = speed, own = view.own, dead = view.dead or (view.model:GetAttribute("Pilot") or 0) == 0 and not d.air }, dt)
	if d.class == "jet" and not view.own then
		if Audio.flyby(view, dt) then
			Fx.shake(nil, 0.35)
		end
		if dist < 160 and speed > 200 then
			Fx.shake(view.pos, 0.02)
		end
	end
	for i = n + 1, #P do
		P[i], C[i] = nil, nil
	end
	workspace:BulkMoveTo(P, C, Enum.BulkMoveMode.FireCFrameChanged)
	return burner
end

function X.stop(view)
	if view.fx then
		Audio.stopEngine(view.fx.engine)
		view.fx = nil
	end
end


return X
