--!nonstrict
-- Plays the film scenes from Cuts: builds the set, puts the people in, moves the camera, speaks.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Builder = require(Shared.World.Builder)
local Cuts = require(Shared.Story.Cuts)
local Figure = require(Shared.World.Figure)
local Kit = require(Shared.World.Kit)
local Props = require(Shared.World.Props)
local Audio = require(script.Parent.AudioController)
local Effects = require(script.Parent.HorrorEffects)
local U = require(script.Parent.State)
local Dialogue = require(script.Parent.Ui.DialogueUI)
local K = require(script.Parent.Ui.Kit)
local P: any = { running = nil }
local cam = workspace.CurrentCamera
local gui = K.screen("Film", 30)
gui.Enabled = false
K.new("Frame", { Size = UDim2.fromScale(1, 0.09), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.09), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
local root = K.root(gui)
local tape = K.label(root, "", 22, K.BONE, { Font = K.MONO, Position = UDim2.new(0, 44, 0.09, 24), Size = UDim2.fromOffset(700, 30), TextStrokeTransparency = 0.5 })
local rec = K.label(root, "REC", 20, K.RED, { Font = K.MONO, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0.09, 24), Size = UDim2.fromOffset(90, 30), TextXAlignment = Enum.TextXAlignment.Right })
local card = K.label(root, "", 30, K.BONE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 160), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, LineHeight = 1.4 })
local skip = K.button(root, "SKIP", 14, "menu", function()
	U.fire("skip")
end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -14), Size = UDim2.fromOffset(220, 34), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.DIM })
U.on("skip", function()
	if P.running and not P.skipped then
		P.skipped = true
		skip.Text = "WAITING FOR THE OTHERS"
		if P.own then
			P.stop()
		else
			U.ask("skip")
		end
	end
end)

local function person(kind, parent)
	return if kind == "you" then Figure.you(parent) else Figure.new(kind, parent, if kind == "remnant" then 3 else nil)
end
-- a set, built once per film
local function stage(film, name)
	local s = film.sets[name]
	if not s then
		local def = Cuts.SET[name]
		s = { def = def, origin = CFrame.new(def.origin), cast = {} }
		s.W = Builder.build(def, film.folder, def.n * 31)
		for _, r in s.W.rooms do
			table.insert(film.rooms, r.model)
		end
		film.sets[name] = s
	end
	return s
end
local function actors(film, s, cast)
	for id, c in cast or {} do
		if not film.cast[id] then
			local a: any = { id = id, x = 0, z = 0 }
			if c.prop then
				a.model = Kit.model(film.folder, id)
				a.at = s.origin * CFrame.new(c.x, 0, c.z) * CFrame.Angles(0, math.rad(c.yaw or 0), 0)
				Props[c.prop].build(Kit.pen(a.model, a.at, false), Kit.dice(5))
				a.parts, a.off = {}, {}
				for _, p in a.model:GetDescendants() do
					if p:IsA("BasePart") then
						table.insert(a.parts, p)
						table.insert(a.off, a.at:ToObjectSpace(p.CFrame))
					end
				end
			else
				a.fig = person(c[1], film.folder)
				a.at = s.origin * CFrame.new(c[2], 0, c[3]) * CFrame.Angles(0, math.rad(c[4]), 0)
				a.pose = c.pose or "stand"
				a.head = if a.pose == "sit" and s.def.n == 105 then -0.4 else 0
				a.fig:sleepEyes(a.pose == "sleep")
				a.fig:pose(a.at, a.pose, { head = { a.head } })
				if c.hide then
					a.fig:show(0)
				end
				a.on = c.on
			end
			film.cast[id] = a
		end
	end
end
local ACT = {}
function ACT.slide(film, a, dx, dz, secs)
	a.move = { from = a.at, by = Vector3.new(dx, 0, dz), t0 = film.t, secs = secs }
end
function ACT.walk(film, a, dx, dz, secs)
	a.move = { from = a.at, by = Vector3.new(dx, 0, dz), t0 = film.t, secs = secs, steps = true }
end
function ACT.show(_, a)
	a.fig:show(1)
end
function ACT.hide(_, a)
	a.fig:show(0)
end
function ACT.face(film, a, yaw)
	a.turn = { from = a.at, to = CFrame.new(a.at.Position) * CFrame.Angles(0, math.rad(yaw), 0), t0 = film.t, secs = 0.9 }
end
function ACT.stare(film, a) -- looks into the camera, all of them at the same moment
	local to = cam.CFrame.Position
	local yaw = a.at:PointToObjectSpace(to)
	a.look = { yaw = math.clamp(math.atan2(-yaw.X, -yaw.Z), -1.5, 1.5), t0 = film.t }
end
function ACT.eyes(_, a)
	a.fig:sleepEyes(false)
end
function ACT.blackout(_, a)
	a.fig:black()
end
function ACT.pose(film, a, name)
	a.pose = name
	_ = film
end
function ACT.face13(film, a)
	a.fig:face(1)
	film.unface = { a, film.t + 0.14 }
end
local FREE = {}
function FREE.sound(film, name)
	table.insert(film.sounds, Audio.play(name, nil, 0.9))
end
function FREE.hush()
	Audio.hush(6)
end
function FREE.glitch()
	Effects.glitch(0.3)
end
function FREE.lamp(film, v)
	for _, m in film.rooms do
		m:SetAttribute("Lit", v)
	end
end
function FREE.shake(film, v, secs)
	film.shake = { v, film.t + secs }
end
function FREE.fade(_, secs)
	Effects.fade(1, secs)
end
function FREE.freeze(film)
	film.frozen = true
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function animate(film, dt)
	for id, a in film.cast do
		local m = a.move
		local extra = { head = { a.head or 0 } }
		if m then
			local k = math.clamp((film.t - m.t0) / m.secs, 0, 1)
			if not film.frozen then
				a.at = CFrame.new(m.by * k) * m.from
			end
			if m.steps and k < 1 then
				local e = Figure.walk(film.t * 5, 0.42)
				e.head = extra.head
				extra = e
			end
		end
		if a.turn then
			a.at = a.turn.from:Lerp(a.turn.to, smooth((film.t - a.turn.t0) / a.turn.secs))
		end
		if a.look then
			local k = smooth((film.t - a.look.t0) / 0.25)
			extra.head = { (a.head or 0) * (1 - k), 0, a.look.yaw * 0.75 * k }
			extra.torso = { 0, 0, a.look.yaw * 0.25 * k }
		end
		if a.model then
			local now = table.create(#a.off)
			for i, o in a.off do
				now[i] = a.at * o
			end
			workspace:BulkMoveTo(a.parts, now, Enum.BulkMoveMode.FireCFrameChanged)
		elseif a.fig then
			local at = a.at
			if a.on and film.cast[a.on] then
				at = film.cast[a.on].at * CFrame.new(0, 1.2, -1)
			end
			if a.pose == "stand" and not film.frozen then
				extra.torso = extra.torso or { math.sin(film.t * 0.9 + #id) * 0.012 }
			end
			a.fig:pose(at, a.pose, extra)
		end
	end
	if film.unface and film.t > film.unface[2] then
		film.unface[1].fig:face(0)
		film.unface = nil
	end
	_ = dt
end
local function camera(film, s, shot, k)
	local a, b = shot.cam, shot.to or shot.cam
	local e = smooth(k)
	local v = table.create(6)
	for i = 1, 6 do
		v[i] = a[i] + (b[i] - a[i]) * e
	end
	local base = if shot.on then film.cast[shot.on].at else s.origin
	local from, to = base * Vector3.new(v[1], v[2], v[3]), base * Vector3.new(v[4], v[5], v[6])
	local sway = if U.prefs.reduced then 0 else 0.03
	from += Vector3.new(math.sin(film.t * 0.7), math.sin(film.t * 0.9 + 2), 0) * sway
	local cf = CFrame.lookAt(from, to)
	if film.shake and film.t < film.shake[2] and not U.prefs.reduced then
		local q = film.shake[1]
		cf *= CFrame.new((math.random() - 0.5) * q, (math.random() - 0.5) * q, 0)
	end
	cam.CFrame, cam.FieldOfView = cf, shot.fov or 60
end
-- everything that will be said, so that the voices are there in time
function P.lines(id)
	local out = {}
	for _, s in Cuts.CUT[id].shots do
		for _, l in s.say or {} do
			table.insert(out, l)
		end
	end
	return out
end
function P.play(id: string, from: number?, own: boolean?)
	P.stop()
	local cut = Cuts.CUT[id]
	local film: any = { id = id, t = 0, folder = Kit.model(workspace, "Film"), sets = {}, cast = {}, rooms = {}, sounds = {} }
	P.running, P.own, P.skipped = film, own, false
	U.mode = "cut"
	K.close()
	Dialogue.clear()
	gui.Enabled = true
	skip.Visible, skip.Text = not cut.short, if U.input == "touch" then "SKIP" elseif U.input == "pad" then "A   SKIP" else "SPACE   SKIP"
	Audio.place({ [cut.sound or "drone"] = 0.8 })
	Effects.warm, Effects.hunt = cut.warm == true, false
	Effects.black(1)
	local start = from or 0
	local clock = 0
	for i, shot in cut.shots do
		local secs = Cuts.shot(shot)
		if clock + secs > start then
			local s
			if not shot.black then
				s = stage(film, shot.set or cut.set)
				if not shot.set or shot.set == cut.set then
					actors(film, stage(film, cut.set), cut.cast)
				end
				actors(film, s, shot.cast)
				Effects.light(if s.def.dawn then "dawn" else "night")
			end
			cam.CameraType = Enum.CameraType.Scriptable
			Effects.vhs = shot.vhs ~= nil
			tape.Text, rec.Visible = shot.vhs or "", shot.vhs ~= nil
			card.Text = shot.text or ""
			if shot.vhs then
				Audio.play("click", nil, 0.6)
			end
			if shot.black then
				Effects.black(1)
			elseif i == 1 or cut.shots[i - 1].black then
				Effects.fade(0, 1.2)
			else
				Effects.black(0)
			end
			local acts = table.clone(shot.acts or {})
			table.sort(acts, function(a, b)
				return a[1] < b[1]
			end)
			local talk, at = {}, 0
			for _, l in shot.say or {} do
				at += l[3] or 0
				table.insert(talk, { at, l })
				at += (require(Shared.Story.Speech).time(l[2])) + 0.25
			end
			local t = math.max(0, start - clock)
			while t < secs and P.running == film do
				while acts[1] and acts[1][1] <= t do
					local q = table.remove(acts, 1) :: any
					if FREE[q[2]] then
						FREE[q[2]](film, table.unpack(q, 3))
					else
						ACT[q[2]](film, assert(film.cast[q[3]], id .. ": nobody called " .. tostring(q[3])), table.unpack(q, 4))
					end
				end
				while talk[1] and talk[1][1] <= t do
					local l = (table.remove(talk, 1) :: any)[2]
					Dialogue.line(l[1], l[2])
				end
				rec.TextTransparency = if film.t % 1.4 < 0.9 then 0 else 1
				animate(film, 0)
				if s then
					camera(film, s, shot, t / secs)
				end
				local dt = RunService.PreRender:Wait()
				t += dt
				film.t += dt
			end
		end
		clock += secs
		if P.running ~= film then
			return
		end
	end
	P.stop()
end
function P.stop()
	local film = P.running
	if not film then
		return
	end
	P.running = nil
	film.folder:Destroy()
	for _, s in film.sounds do
		if s then
			s:Stop()
		end
	end
	gui.Enabled = false
	card.Text = ""
	Dialogue.clear()
	Effects.vhs, Effects.warm = false, false
	Effects.light("night")
	U.fire("filmdone", film.id)
end
return P
